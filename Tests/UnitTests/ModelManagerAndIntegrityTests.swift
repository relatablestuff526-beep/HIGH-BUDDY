import XCTest
import CryptoKit
@testable import HighBuddy

@MainActor
final class ModelManagerAndIntegrityTests: XCTestCase {
    private var tempDir: URL!
    private var bundleDir: URL!

    override func setUpWithError() throws {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent("HighBuddyModelTests-\(UUID().uuidString)", isDirectory: true)
        tempDir = base.appendingPathComponent("Models", isDirectory: true)
        bundleDir = base.appendingPathComponent("BundleResources", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: bundleDir.appendingPathComponent("BundledModels", isDirectory: true), withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let parent = tempDir?.deletingLastPathComponent() {
            try? FileManager.default.removeItem(at: parent)
        }
    }

    func testRegistryContainsVerifiedPrimaryAndAlternativeModels() {
        let catalog = AIModelRegistry.catalog
        XCTAssertGreaterThanOrEqual(catalog.count, 5)

        let ids = Set(catalog.map(\.id))
        XCTAssertEqual(ids.count, catalog.count, "Model IDs must be unique")
        XCTAssertNotNil(AIModelRegistry.descriptor(for: AIModelRegistry.flagshipModelID))
        XCTAssertNotNil(AIModelRegistry.descriptor(for: AIModelRegistry.bundledStarterModelID))

        for model in catalog {
            XCTAssertEqual(model.downloadURL.scheme, "https", "All model downloads must use HTTPS")
            XCTAssertTrue(model.fileName.hasSuffix(".gguf"))
            XCTAssertGreaterThan(model.expectedSizeBytes, 100_000_000)
            XCTAssertFalse(model.license.isEmpty)
            XCTAssertFalse(model.sourceRepository.isEmpty)
        }
    }

    func testGGUFIntegrityVerificationAcceptsValidHeaderAndMatchingSHA256() throws {
        let fileURL = tempDir.appendingPathComponent("valid-test.gguf")
        var data = Data([0x47, 0x47, 0x55, 0x46]) // "GGUF"
        var version: UInt32 = 3
        withUnsafeBytes(of: &version) { data.append(contentsOf: $0) }
        data.append(Data(repeating: 0xAB, count: 4096))
        try data.write(to: fileURL)

        let expectedHash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        let report = AIModelManager.verifyModelFile(at: fileURL, expectedSHA256: expectedHash, minimumBytes: 1024)
        XCTAssertTrue(report.isValid)
        XCTAssertTrue(report.isValidGGUF)
        XCTAssertNil(report.failureReason)
        XCTAssertEqual(report.sha256Hex, expectedHash)
    }

    func testGGUFIntegrityVerificationRejectsCorruptHeaderAndMismatchedSHA256() throws {
        // 1. Bad magic bytes
        let badMagicURL = tempDir.appendingPathComponent("bad-magic.gguf")
        try Data(repeating: 0x20, count: 4096).write(to: badMagicURL)
        let badMagicReport = AIModelManager.verifyModelFile(at: badMagicURL, expectedSHA256: nil, minimumBytes: 1024)
        XCTAssertFalse(badMagicReport.isValid)
        XCTAssertFalse(badMagicReport.isValidGGUF)

        // 2. Valid header but SHA-256 mismatch
        let tamperedURL = tempDir.appendingPathComponent("tampered.gguf")
        var data = Data([0x47, 0x47, 0x55, 0x46, 0x03, 0x00, 0x00, 0x00])
        data.append(Data(repeating: 0x11, count: 4096))
        try data.write(to: tamperedURL)
        let mismatchReport = AIModelManager.verifyModelFile(
            at: tamperedURL,
            expectedSHA256: String(repeating: "0", count: 64),
            minimumBytes: 1024
        )
        XCTAssertFalse(mismatchReport.isValid)
        XCTAssertNotNil(mismatchReport.failureReason)
    }

    func testGGUFIntegrityVerificationRejectsTruncatedFile() throws {
        let tinyURL = tempDir.appendingPathComponent("tiny.gguf")
        try Data([0x47, 0x47, 0x55, 0x46, 0x03, 0x00, 0x00, 0x00]).write(to: tinyURL)
        let report = AIModelManager.verifyModelFile(at: tinyURL, expectedSHA256: nil, minimumBytes: 1024)
        XCTAssertFalse(report.isValid)
        XCTAssertNotNil(report.failureReason)
    }

    func testBundledModelDiscoveryAndIncompleteCleanup() throws {
        // Stage a valid GGUF matching the bundled starter model filename in BundledModels/
        let starter = AIModelRegistry.descriptor(for: AIModelRegistry.bundledStarterModelID)!
        let bundledFile = bundleDir
            .appendingPathComponent("BundledModels", isDirectory: true)
            .appendingPathComponent(starter.fileName)
        var validData = Data([0x47, 0x47, 0x55, 0x46, 0x03, 0x00, 0x00, 0x00])
        validData.append(Data(repeating: 0x42, count: 4096))
        try validData.write(to: bundledFile)

        // Stage an incomplete .part file
        let partialFile = tempDir.appendingPathComponent("incomplete.gguf.part")
        try Data(repeating: 0x00, count: 128).write(to: partialFile)

        let manager = AIModelManager(
            catalog: AIModelRegistry.catalog,
            activeModelID: starter.id,
            modelsDirectory: tempDir,
            bundleResourceURL: bundleDir
        )

        XCTAssertTrue(manager.isInstalled(modelID: starter.id))
        XCTAssertEqual(manager.activeModelURL, bundledFile)
        XCTAssertFalse(manager.incompleteFilesDetected.isEmpty)

        manager.cleanupIncompleteDownloads()
        XCTAssertTrue(manager.incompleteFilesDetected.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: partialFile.path))
    }

    func testDownloadedModelSelectionAndDeletion() throws {
        let fastModel = AIModelRegistry.descriptor(for: "qwen3.5-0.8b-q4km")!
        let localURL = tempDir.appendingPathComponent(fastModel.fileName)
        var data = Data([0x47, 0x47, 0x55, 0x46, 0x03, 0x00, 0x00, 0x00])
        data.append(Data(repeating: 0x55, count: 4096))
        try data.write(to: localURL)

        let manager = AIModelManager(
            catalog: AIModelRegistry.catalog,
            activeModelID: AIModelRegistry.bundledStarterModelID,
            modelsDirectory: tempDir,
            bundleResourceURL: bundleDir
        )

        XCTAssertTrue(manager.isInstalled(modelID: fastModel.id))
        XCTAssertTrue(manager.selectActiveModel(fastModel.id))
        XCTAssertEqual(manager.activeModelID, fastModel.id)
        XCTAssertGreaterThan(manager.totalDownloadedBytes, 0)

        manager.deleteDownloadedModel(modelID: fastModel.id)
        XCTAssertFalse(manager.isInstalled(modelID: fastModel.id))
        XCTAssertEqual(manager.totalDownloadedBytes, 0)
    }
}
