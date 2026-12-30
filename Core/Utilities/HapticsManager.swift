import Foundation
import CoreHaptics
import UIKit

/// Tactile feedback manager using Core Haptics with graceful UIKit fallback.
@MainActor
public final class HapticsManager {
    public static let shared = HapticsManager()

    private var engine: CHHapticEngine?
    public var isEnabled: Bool = true

    private init() {
        prepareEngineIfSupported()
    }

    private func prepareEngineIfSupported() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let newEngine = try CHHapticEngine()
            newEngine.stoppedHandler = { _ in }
            newEngine.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            try newEngine.start()
            self.engine = newEngine
        } catch {
            self.engine = nil
        }
    }

    public func tap(intensity: CGFloat = 0.6) {
        guard isEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: intensity > 0.7 ? .medium : .light)
        generator.impactOccurred(intensity: intensity)
    }

    public func success() {
        guard isEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    public func warning() {
        guard isEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }

    public func selection() {
        guard isEnabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }

    /// Plays a gentle, rhythmic haptic wave suited for breathing exercises in Comfort Mode.
    public func playBreathingPulse(duration: TimeInterval = 0.45, intensity: Float = 0.45) {
        guard isEnabled else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            tap(intensity: CGFloat(intensity))
            return
        }

        if engine == nil {
            prepareEngineIfSupported()
        }

        guard let engine else {
            tap(intensity: CGFloat(intensity))
            return
        }

        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [intensityParam, sharpnessParam],
            relativeTime: 0,
            duration: duration
        )

        do {
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            try engine.start()
            let player = try engine.makePlayer(withPattern: pattern)
            try player.start(atTime: 0)
        } catch {
            tap(intensity: CGFloat(intensity))
        }
    }
}
