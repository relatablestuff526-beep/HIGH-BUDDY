import Foundation
import LocalAuthentication

public enum BiometryKind: String, Sendable {
    case faceID = "Face ID"
    case touchID = "Touch ID"
    case opticID = "Optic ID"
    case passcode = "Device Passcode"
}

@MainActor
public final class BiometricAuthService: ObservableObject {
    @Published public private(set) var isLocked: Bool = false
    @Published public private(set) var lastError: String?

    public init() {}

    public var availableBiometry: BiometryKind {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .passcode
        }
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        case .opticID: return .opticID
        default: return .passcode
        }
    }

    public var canAuthenticate: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
    }

    public func lockIfEnabled(_ enabled: Bool) {
        if enabled {
            isLocked = true
        } else {
            isLocked = false
        }
    }

    public func unlock() async -> Bool {
        let context = LAContext()
        context.localizedFallbackTitle = "Use Passcode"
        var error: NSError?
        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        guard context.canEvaluatePolicy(policy, error: &error) else {
            // Device/Simulator has no passcode or biometrics enrolled; unlock gracefully and inform user.
            lastError = "No biometrics or device passcode configured on this device."
            isLocked = false
            return true
        }

        do {
            let success = try await context.evaluatePolicy(
                policy,
                localizedReason: "Unlock your private HIGH BUDDY conversations and notes."
            )
            isLocked = !success
            lastError = success ? nil : "Authentication was canceled."
            return success
        } catch {
            lastError = error.localizedDescription
            isLocked = true
            return false
        }
    }
}
