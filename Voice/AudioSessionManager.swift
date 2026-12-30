import Foundation
import AVFoundation

/// Manages AVAudioSession configuration and audio interruption / route-change recovery.
@MainActor
public final class AudioSessionManager: ObservableObject {
    public static let shared = AudioSessionManager()

    @Published public private(set) var isInterrupted: Bool = false
    @Published public private(set) var lastRouteDescription: String = "Speaker"

    public var onInterruptionBegan: (() -> Void)?
    public var onInterruptionEnded: ((Bool) -> Void)?

    private var observersInstalled = false

    private init() {
        installObservers()
    }

    public func configureForVoiceConversation() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(
            .playAndRecord,
            mode: .voiceChat,
            options: [.defaultToSpeaker, .allowBluetooth, .duckOthers]
        )
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        updateCurrentRouteDescription()
    }

    public func configureForPlaybackOnly() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try session.setActive(true)
        updateCurrentRouteDescription()
    }

    public func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func updateCurrentRouteDescription() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        lastRouteDescription = outputs.first?.portName ?? "Speaker"
    }

    private func installObservers() {
        guard !observersInstalled else { return }
        observersInstalled = true

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let self else { return }
            let info = notification.userInfo
            let rawType = info?[AVAudioSessionInterruptionTypeKey] as? UInt
            let type = rawType.flatMap(AVAudioSession.InterruptionType.init(rawValue:))

            Task { @MainActor in
                switch type {
                case .began:
                    self.isInterrupted = true
                    self.onInterruptionBegan?()
                case .ended:
                    self.isInterrupted = false
                    let rawOptions = info?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                    let shouldResume = AVAudioSession.InterruptionOptions(rawValue: rawOptions).contains(.shouldResume)
                    self.onInterruptionEnded?(shouldResume)
                default:
                    break
                }
            }
        }

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateCurrentRouteDescription()
            }
        }
    }
}
