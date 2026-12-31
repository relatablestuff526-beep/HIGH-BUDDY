import Foundation
import UIKit
import Metal
import Darwin

public struct DeviceCapabilities: Equatable, Sendable {
    public let totalMemoryBytes: UInt64
    public let availableMemoryBytes: UInt64
    public let processorCount: Int
    public let supportsMetal: Bool
    public let gpuName: String
    public let thermalState: ProcessInfo.ThermalState

    public var totalMemoryGB: Double {
        Double(totalMemoryBytes) / 1_073_741_824.0
    }

    public var availableMemoryGB: Double {
        Double(availableMemoryBytes) / 1_073_741_824.0
    }

    public var recommendedMaxContextLength: Int {
        if totalMemoryGB >= 11.0 { return 8192 }
        if totalMemoryGB >= 7.5 { return 4096 }
        return 2048
    }

    public var recommendedInferenceThreads: Int {
        let base = max(2, min(6, processorCount - 2))
        switch thermalState {
        case .critical: return 2
        case .serious: return max(2, base - 1)
        default: return base
        }
    }

    public var thermalDescription: String {
        switch thermalState {
        case .nominal: return "Nominal"
        case .fair: return "Warm"
        case .serious: return "Hot (Throttling)"
        case .critical: return "Critical (Cooldown)"
        @unknown default: return "Unknown"
        }
    }
}

/// Inspects real runtime hardware memory, Metal GPU availability, and thermal/memory pressure.
/// Never hardcodes iPhone model assumptions.
@MainActor
public final class DevicePerformanceMonitor: ObservableObject {
    @Published public private(set) var capabilities: DeviceCapabilities
    @Published public private(set) var memoryWarningCount: Int = 0
    @Published public private(set) var lastMetrics: AIGenerationMetrics?

    public var onCriticalMemoryPressure: (() -> Void)?

    private var thermalObserver: NSObjectProtocol?
    private var memoryObserver: NSObjectProtocol?

    public init() {
        self.capabilities = Self.snapshotCapabilities()
        installObservers()
    }

    deinit {
        if let thermalObserver { NotificationCenter.default.removeObserver(thermalObserver) }
        if let memoryObserver { NotificationCenter.default.removeObserver(memoryObserver) }
    }

    private static let cachedMetalInfo: (supportsMetal: Bool, gpuName: String) = {
        let device = MTLCreateSystemDefaultDevice()
        return (device != nil, device?.name ?? "CPU Fallback")
    }()

    public func refresh() {
        let updated = Self.snapshotCapabilities()
        if updated != capabilities {
            capabilities = updated
        }
    }

    public func recordMetrics(_ metrics: AIGenerationMetrics) {
        lastMetrics = metrics
        refresh()
    }

    /// Pure, read-only compatibility check safe to call during SwiftUI view body evaluation.
    public func canComfortablyLoad(estimatedMemoryBytes: UInt64) -> (compatible: Bool, advisory: String) {
        let requiredGB = Double(estimatedMemoryBytes) / 1_073_741_824.0
        let totalGB = capabilities.totalMemoryGB
        let availableGB = capabilities.availableMemoryGB

        // On iOS, apps typically receive ~55-70% of physical RAM before Jetsam termination
        let safeBudgetGB = max(availableGB, totalGB * 0.58)
        if requiredGB <= safeBudgetGB * 0.85 {
            return (true, String(format: "Recommended (needs ~%.1f GB, device has %.1f GB RAM)", requiredGB, totalGB))
        } else if requiredGB <= safeBudgetGB * 1.05 {
            return (true, String(format: "Tight fit (needs ~%.1f GB — close heavy background apps)", requiredGB))
        } else {
            return (false, String(format: "Exceeds safe RAM budget (needs ~%.1f GB, device %.1f GB RAM)", requiredGB, totalGB))
        }
    }

    public nonisolated static func currentProcessMemoryMB() -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size) / 4
        let result: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return max(1, Int(info.phys_footprint / (1024 * 1024)))
    }

    public static func snapshotCapabilities() -> DeviceCapabilities {
        let info = ProcessInfo.processInfo
        let total = info.physicalMemory
        let available = UInt64(os_proc_available_memory())
        return DeviceCapabilities(
            totalMemoryBytes: total,
            availableMemoryBytes: available,
            processorCount: info.activeProcessorCount,
            supportsMetal: cachedMetalInfo.supportsMetal,
            gpuName: cachedMetalInfo.gpuName,
            thermalState: info.thermalState
        )
    }

    private func installObservers() {
        thermalObserver = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }

        memoryObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.memoryWarningCount += 1
                self?.refresh()
                self?.onCriticalMemoryPressure?()
            }
        }
    }
}
