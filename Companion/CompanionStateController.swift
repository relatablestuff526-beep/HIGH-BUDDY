import Foundation
import Combine

@MainActor
public final class CompanionStateController: ObservableObject {
    @Published public var currentMood: CompanionMood = .happy
    @Published public var audioEnergy: CGFloat = 0.0
    @Published public var statusLine: String = "Ready to hang out"

    public init() {}

    public func setMood(_ mood: CompanionMood, customStatus: String? = nil) {
        currentMood = mood
        statusLine = customStatus ?? mood.statusSubtitle
    }

    public func updateAudioEnergy(_ level: CGFloat) {
        audioEnergy = min(max(level, 0), 1)
    }
}
