import Foundation
import CryptoKit

public enum ModelInstallSource: String, Codable, Equatable, Sendable {
    case bundled = "Bundled in App"
    case downloaded = "Downloaded"
}

public enum ModelDownloadState: Equatable, Sendable {
    case notInstalled
    case downloading(progress: Double, downloadedBytes: Int64, totalBytes: Int64)
    case paused(progress: Double, resumeDataAvailable: Bool)
    case verifying
    case installed(source: ModelInstallSource, fileSizeBytes: UInt64, sha256Prefix: String)
    case failed(message: String)

    public var isInstalled: Bool {
        if case .installed = self { return true }
        return false
    }

    public var isActiveDownload: Bool {
        if case .downloading = self { return true }
        if case .verifying = self { return true }
        return false
    }
}

public struct ModelIntegrityReport: Equatable, Sendable {
    public let isValidGGUF: Bool
    public let fileSizeBytes: UInt64
    public let sha256Hex: String
    public let failureReason: String?

    public var isValid: Bool { isValidGGUF && failureReason == nil }
}

/// Complete local model download, pause/resume, cancel/retry, GGUF + SHA-256 verification,
/// bundled-model discovery, active model selection, and storage manager.
@MainActor
public final class AIModelManager: NSObject, ObservableObject {
    @Published public private(set) var states: [String: ModelDownloadState] = [:]
    @Published public private(set) var activeModelID: String
    @Published public private(set) var totalDownloadedBytes: UInt64 = 0
    @Published public private(set) var incompleteFilesDetected: [String] = []

    public let catalog: [AIModelDescriptor]
    private let modelsDirectory: URL
    private let resumeDataDirectory: URL
    private let fileManager: FileManager
    private let bundleResourceURL: URL?

    private var urlSession: URLSession!
    private var activeTasks: [String: URLSessionDownloadTask] = [:]
    private var taskToModelID: [Int: String] = [:]
    private var verifiedDigests: [String: String] = [:]

    public init(
        catalog: [AIModelDescriptor] = AIModelRegistry.catalog,
        activeModelID: String = AIModelRegistry.bundledStarterModelID,
        modelsDirectory: URL? = nil,
        bundleResourceURL: URL? = Bundle.main.resourceURL,
        fileManager: FileManager = .default
    ) {
        self.catalog = catalog
        self.activeModelID = activeModelID
        self.fileManager = fileManager
        self.bundleResourceURL = bundleResourceURL

        let appSupport = modelsDirectory ?? fileManager
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("HighBuddy/Models", isDirectory: true)
        self.modelsDirectory = appSupport
        self.resumeDataDirectory = appSupport.appendingPathComponent("ResumeData", isDirectory: true)

        super.init()

        try? fileManager.createDirectory(at: self.modelsDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: self.resumeDataDirectory, withIntermediateDirectories: true)

        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 60 * 60 * 2 // 2 hours max for multi-GB models
        self.urlSession = URLSession(configuration: config, delegate: self, delegateQueue: .main)

        scanInstalledAndIncompleteModels()
    }

    // MARK: - Paths & Discovery

    public func downloadedURL(for model: AIModelDescriptor) -> URL {
        modelsDirectory.appendingPathComponent(model.fileName)
    }

    public func bundledURL(for model: AIModelDescriptor) -> URL? {
        guard let root = bundleResourceURL else { return nil }
        let candidate = root
            .appendingPathComponent("BundledModels", isDirectory: true)
            .appendingPathComponent(model.fileName)
        if fileManager.fileExists(atPath: candidate.path) {
            return candidate
        }
        let flatCandidate = root.appendingPathComponent(model.fileName)
        if fileManager.fileExists(atPath: flatCandidate.path) {
            return flatCandidate
        }
        return nil
    }

    public func resolvedLocalURL(for modelID: String) -> URL? {
        guard let model = catalog.first(where: { $0.id == modelID }) else { return nil }
        let downloaded = downloadedURL(for: model)
        if fileManager.fileExists(atPath: downloaded.path) {
            return downloaded
        }
        return bundledURL(for: model)
    }

    public var activeModelDescriptor: AIModelDescriptor? {
        catalog.first { $0.id == activeModelID }
    }

    public var activeModelURL: URL? {
        resolvedLocalURL(for: activeModelID)
    }

    public var installedModels: [AIModelDescriptor] {
        catalog.filter { states[$0.id]?.isInstalled == true }
    }

    public func isInstalled(modelID: String) -> Bool {
        states[modelID]?.isInstalled == true
    }

    public func scanInstalledAndIncompleteModels() {
        var downloadedSum: UInt64 = 0
        var incomplete: [String] = []

        for model in catalog {
            // Do not overwrite an in-flight download state
            if states[model.id]?.isActiveDownload == true { continue }

            let dlURL = downloadedURL(for: model)
            if fileManager.fileExists(atPath: dlURL.path),
               let attrs = try? fileManager.attributesOfItem(atPath: dlURL.path),
               let size = attrs[.size] as? UInt64,
               Self.hasValidGGUFHeader(at: dlURL) {
                downloadedSum += size
                let prefix = verifiedDigests[model.id] ?? "GGUF verified"
                states[model.id] = .installed(source: .downloaded, fileSizeBytes: size, sha256Prefix: prefix)
            } else if let bundled = bundledURL(for: model),
                      let attrs = try? fileManager.attributesOfItem(atPath: bundled.path),
                      let size = attrs[.size] as? UInt64,
                      Self.hasValidGGUFHeader(at: bundled) {
                let prefix = verifiedDigests[model.id] ?? "Bundled GGUF"
                states[model.id] = .installed(source: .bundled, fileSizeBytes: size, sha256Prefix: prefix)
            } else if fileManager.fileExists(atPath: resumeFileURL(for: model.id).path) {
                incomplete.append(model.name)
                states[model.id] = .paused(progress: 0, resumeDataAvailable: true)
            } else {
                states[model.id] = .notInstalled
            }
        }

        // Detect stray .part files
        if let contents = try? fileManager.contentsOfDirectory(at: modelsDirectory, includingPropertiesForKeys: nil) {
            for url in contents where url.pathExtension == "part" {
                incomplete.append(url.lastPathComponent)
            }
        }

        totalDownloadedBytes = downloadedSum
        incompleteFilesDetected = incomplete

        // If active model isn't installed yet, auto-select the first installed model if available
        if resolvedLocalURL(for: activeModelID) == nil, let firstInstalled = installedModels.first {
            activeModelID = firstInstalled.id
        }
    }

    public func selectActiveModel(_ modelID: String) -> Bool {
        guard resolvedLocalURL(for: modelID) != nil else { return false }
        activeModelID = modelID
        return true
    }

    // MARK: - Download Lifecycle (Download / Pause / Resume / Cancel / Retry / Delete)

    public func startDownload(modelID: String) {
        guard let model = catalog.first(where: { $0.id == modelID }) else { return }
        guard activeTasks[modelID] == nil else { return }

        // Enforce HTTPS provenance only
        guard model.downloadURL.scheme?.lowercased() == "https" else {
            states[modelID] = .failed(message: "Refused non-HTTPS model URL.")
            return
        }

        // Check resume data first for automatic recovery of interrupted downloads
        let resumePath = resumeFileURL(for: modelID)
        let task: URLSessionDownloadTask
        if let resumeData = try? Data(contentsOf: resumePath), !resumeData.isEmpty {
            task = urlSession.downloadTask(withResumeData: resumeData)
            try? fileManager.removeItem(at: resumePath)
        } else {
            var request = URLRequest(url: model.downloadURL)
            request.setValue("HighBuddy-iOS/2.0 (LocalLLM)", forHTTPHeaderField: "User-Agent")
            task = urlSession.downloadTask(with: request)
        }

        activeTasks[modelID] = task
        taskToModelID[task.taskIdentifier] = modelID
        states[modelID] = .downloading(progress: 0, downloadedBytes: 0, totalBytes: Int64(model.expectedSizeBytes))
        task.resume()
    }

    public func pauseDownload(modelID: String) {
        guard let task = activeTasks[modelID] else { return }
        let currentProgress: Double = {
            if case .downloading(let p, _, _) = states[modelID] { return p }
            return 0
        }()
        activeTasks.removeValue(forKey: modelID)
        taskToModelID.removeValue(forKey: task.taskIdentifier)

        task.cancel { [weak self] resumeData in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let resumeData, !resumeData.isEmpty {
                    try? resumeData.write(to: self.resumeFileURL(for: modelID), options: .atomic)
                    self.states[modelID] = .paused(progress: currentProgress, resumeDataAvailable: true)
                } else {
                    self.states[modelID] = .paused(progress: currentProgress, resumeDataAvailable: false)
                }
            }
        }
    }

    public func resumeDownload(modelID: String) {
        startDownload(modelID: modelID)
    }

    public func cancelDownload(modelID: String) {
        if let task = activeTasks.removeValue(forKey: modelID) {
            taskToModelID.removeValue(forKey: task.taskIdentifier)
            task.cancel()
        }
        try? fileManager.removeItem(at: resumeFileURL(for: modelID))
        scanInstalledAndIncompleteModels()
    }

    public func retryDownload(modelID: String) {
        try? fileManager.removeItem(at: resumeFileURL(for: modelID))
        startDownload(modelID: modelID)
    }

    public func deleteDownloadedModel(modelID: String) {
        cancelDownload(modelID: modelID)
        guard let model = catalog.first(where: { $0.id == modelID }) else { return }
        let target = downloadedURL(for: model)
        try? fileManager.removeItem(at: target)
        verifiedDigests.removeValue(forKey: modelID)
        scanInstalledAndIncompleteModels()
    }

    public func cleanupIncompleteDownloads() {
        if let resumeFiles = try? fileManager.contentsOfDirectory(at: resumeDataDirectory, includingPropertiesForKeys: nil) {
            resumeFiles.forEach { try? fileManager.removeItem(at: $0) }
        }
        if let contents = try? fileManager.contentsOfDirectory(at: modelsDirectory, includingPropertiesForKeys: nil) {
            for url in contents where url.pathExtension == "part" {
                try? fileManager.removeItem(at: url)
            }
        }
        scanInstalledAndIncompleteModels()
    }

    // MARK: - Integrity Verification (GGUF Magic + Streaming SHA-256 + Size Sanity)

    public nonisolated static func hasValidGGUFHeader(at url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        guard let header = try? handle.read(upToCount: 4), header.count == 4 else { return false }
        // "GGUF" magic bytes: 0x47 0x47 0x55 0x46
        return header[0] == 0x47 && header[1] == 0x47 && header[2] == 0x55 && header[3] == 0x46
    }

    public nonisolated static func verifyModelFile(
        at url: URL,
        expectedSHA256: String? = nil,
        minimumBytes: UInt64 = 1024
    ) -> ModelIntegrityReport {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? UInt64 else {
            return ModelIntegrityReport(isValidGGUF: false, fileSizeBytes: 0, sha256Hex: "", failureReason: "File not readable.")
        }

        guard size >= minimumBytes else {
            return ModelIntegrityReport(isValidGGUF: false, fileSizeBytes: size, sha256Hex: "", failureReason: "File is unexpectedly small or truncated (\(size) bytes).")
        }

        guard hasValidGGUFHeader(at: url) else {
            return ModelIntegrityReport(isValidGGUF: false, fileSizeBytes: size, sha256Hex: "", failureReason: "Invalid GGUF magic header (expected 'GGUF').")
        }

        guard let handle = try? FileHandle(forReadingFrom: url) else {
            return ModelIntegrityReport(isValidGGUF: false, fileSizeBytes: size, sha256Hex: "", failureReason: "Unable to open file for SHA-256 verification.")
        }
        defer { try? handle.close() }

        var hasher = SHA256()
        let chunkSize = 4 * 1024 * 1024 // 4 MB streaming chunks for low peak RAM
        while true {
            let chunk = autoreleasepool { () -> Data? in
                try? handle.read(upToCount: chunkSize)
            }
            guard let chunk, !chunk.isEmpty else { break }
            hasher.update(data: chunk)
        }
        let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()

        if let expected = expectedSHA256?.lowercased(), !expected.isEmpty, digest != expected {
            return ModelIntegrityReport(
                isValidGGUF: true,
                fileSizeBytes: size,
                sha256Hex: digest,
                failureReason: "SHA-256 mismatch (expected \(expected.prefix(12))..., got \(digest.prefix(12))...)."
            )
        }

        return ModelIntegrityReport(isValidGGUF: true, fileSizeBytes: size, sha256Hex: digest, failureReason: nil)
    }

    private func resumeFileURL(for modelID: String) -> URL {
        resumeDataDirectory.appendingPathComponent("\(modelID).resume")
    }
}

extension AIModelManager: URLSessionDownloadDelegate {
    nonisolated public func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let taskID = downloadTask.taskIdentifier
        Task { @MainActor [weak self] in
            guard let self, let modelID = self.taskToModelID[taskID] else { return }
            let expected = totalBytesExpectedToWrite > 0
                ? totalBytesExpectedToWrite
                : Int64(self.catalog.first(where: { $0.id == modelID })?.expectedSizeBytes ?? 1)
            let progress = min(max(Double(totalBytesWritten) / Double(max(1, expected)), 0), 1)
            self.states[modelID] = .downloading(progress: progress, downloadedBytes: totalBytesWritten, totalBytes: expected)
        }
    }

    nonisolated public func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        let taskID = downloadTask.taskIdentifier
        let tempCopy = FileManager.default.temporaryDirectory.appendingPathComponent("hb-dl-\(UUID().uuidString).gguf")
        let moveError: Error?
        do {
            try? FileManager.default.removeItem(at: tempCopy)
            try FileManager.default.moveItem(at: location, to: tempCopy)
            moveError = nil
        } catch {
            moveError = error
        }

        Task { @MainActor [weak self] in
            guard let self, let modelID = self.taskToModelID.removeValue(forKey: taskID),
                  let model = self.catalog.first(where: { $0.id == modelID }) else {
                try? FileManager.default.removeItem(at: tempCopy)
                return
            }
            self.activeTasks.removeValue(forKey: modelID)

            if let moveError {
                self.states[modelID] = .failed(message: "Could not save download: \(moveError.localizedDescription)")
                return
            }

            self.states[modelID] = .verifying
            let expectedSHA = model.expectedSHA256
            let minBytes: UInt64 = max(1_000_000, model.expectedSizeBytes / 4)

            let report = await Task.detached(priority: .utility) {
                AIModelManager.verifyModelFile(at: tempCopy, expectedSHA256: expectedSHA, minimumBytes: minBytes)
            }.value

            guard report.isValid else {
                try? self.fileManager.removeItem(at: tempCopy)
                self.states[modelID] = .failed(message: report.failureReason ?? "Integrity check failed.")
                return
            }

            let destination = self.downloadedURL(for: model)
            do {
                try? self.fileManager.removeItem(at: destination)
                try self.fileManager.moveItem(at: tempCopy, to: destination)
                let shortHash = String(report.sha256Hex.prefix(12))
                self.verifiedDigests[modelID] = "SHA-256 \(shortHash)…"
                self.states[modelID] = .installed(source: .downloaded, fileSizeBytes: report.fileSizeBytes, sha256Prefix: "SHA-256 \(shortHash)…")
                self.activeModelID = modelID
                self.scanInstalledAndIncompleteModels()
            } catch {
                try? self.fileManager.removeItem(at: tempCopy)
                self.states[modelID] = .failed(message: "Failed moving verified model: \(error.localizedDescription)")
            }
        }
    }

    nonisolated public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        let taskID = task.taskIdentifier
        let nsError = error as NSError
        // Ignore explicit pause/cancel
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        let resumeData = nsError.userInfo[NSURLSessionDownloadTaskResumeData] as? Data

        Task { @MainActor [weak self] in
            guard let self, let modelID = self.taskToModelID.removeValue(forKey: taskID) else { return }
            self.activeTasks.removeValue(forKey: modelID)
            if let resumeData, !resumeData.isEmpty {
                try? resumeData.write(to: self.resumeFileURL(for: modelID), options: .atomic)
                self.states[modelID] = .paused(progress: 0, resumeDataAvailable: true)
            } else {
                self.states[modelID] = .failed(message: error.localizedDescription)
            }
        }
    }
}
