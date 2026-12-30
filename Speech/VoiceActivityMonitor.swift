import Foundation
import AVFoundation

/// Computes normalized RMS energy from live audio buffers and tracks voice activity / silence windows.
public final class VoiceActivityMonitor: Sendable {
    public let speechThreshold: Float
    public let silenceDurationSeconds: TimeInterval

    public init(speechThreshold: Float = 0.08, silenceDurationSeconds: TimeInterval = 1.65) {
        self.speechThreshold = speechThreshold
        self.silenceDurationSeconds = silenceDurationSeconds
    }

    public static func normalizedRMS(from buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return 0 }

        var sumSquares: Float = 0
        for i in 0..<frameLength {
            let sample = channelData[i]
            sumSquares += sample * sample
        }
        let rms = sqrt(sumSquares / Float(frameLength))
        // Convert linear RMS into responsive 0.0...1.0 visual scale
        let boosted = min(max(rms * 7.5, 0), 1)
        return boosted
    }

    public func isSpeechDetected(level: Float) -> Bool {
        level >= speechThreshold
    }
}
