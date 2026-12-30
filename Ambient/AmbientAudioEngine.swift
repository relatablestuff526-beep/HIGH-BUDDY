import Foundation
import AVFoundation

/// 100% original procedural on-device ambient soundscape synthesizer using AVAudioEngine + AVAudioSourceNode.
/// Synthesizes Rain, Ocean Waves, Night Wind, Soft White Noise, and Forest Breeze in real time offline with zero copyrighted files.
@MainActor
public final class AmbientAudioEngine: ObservableObject {
    @Published public private(set) var isPlaying: Bool = false
    @Published public var selectedSoundscape: AmbientSoundscape = .rain {
        didSet {
            renderState.soundscapeIndex = AmbientSoundscape.allCases.firstIndex(of: selectedSoundscape) ?? 0
        }
    }
    @Published public var volume: Float = 0.55 {
        didSet {
            renderState.volume = min(max(volume, 0), 1)
            engine.mainMixerNode.outputVolume = renderState.volume
        }
    }
    @Published public var timerMinutesRemaining: Int?
    @Published public private(set) var lastError: String?

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let renderState = ProceduralNoiseState()
    private var countdownTask: Task<Void, Never>?

    public init() {}

    public func togglePlayback() {
        if isPlaying {
            stop()
        } else {
            start()
        }
    }

    public func start() {
        lastError = nil
        do {
            try AudioSessionManager.shared.configureForPlaybackOnly()
            setupGraphIfNeeded()
            renderState.soundscapeIndex = AmbientSoundscape.allCases.firstIndex(of: selectedSoundscape) ?? 0
            renderState.volume = volume
            engine.mainMixerNode.outputVolume = volume
            if !engine.isRunning {
                try engine.start()
            }
            isPlaying = true
        } catch {
            lastError = "Unable to start ambient audio: \(error.localizedDescription)"
            isPlaying = false
        }
    }

    public func stop() {
        if engine.isRunning {
            engine.stop()
        }
        countdownTask?.cancel()
        countdownTask = nil
        timerMinutesRemaining = nil
        isPlaying = false
    }

    public func setSleepTimer(minutes: Int?) {
        countdownTask?.cancel()
        countdownTask = nil
        timerMinutesRemaining = minutes
        guard let minutes, minutes > 0 else { return }

        if !isPlaying { start() }

        countdownTask = Task { [weak self] in
            var remaining = minutes
            while remaining > 0 && !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                guard !Task.isCancelled else { return }
                remaining -= 1
                await MainActor.run {
                    self?.timerMinutesRemaining = remaining
                    if remaining == 0 {
                        self?.stop()
                    }
                }
            }
        }
    }

    private func setupGraphIfNeeded() {
        guard sourceNode == nil else { return }
        let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let validRate = sampleRate > 0 ? sampleRate : 44100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: validRate, channels: 2) else { return }
        let state = self.renderState

        let node = AVAudioSourceNode { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let sr = Float(validRate)
            for frame in 0..<Int(frameCount) {
                let sample = state.nextSample(sampleRate: sr)
                for buffer in abl {
                    guard let ptr = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                    ptr[frame] = sample
                }
            }
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        sourceNode = node
    }
}

/// Lock-free lightweight audio DSP state for real-time soundscape synthesis.
private final class ProceduralNoiseState: @unchecked Sendable {
    var soundscapeIndex: Int = 0
    var volume: Float = 0.55

    private var seed: UInt64 = 0x5DEECE66D
    private var b0: Float = 0
    private var b1: Float = 0
    private var b2: Float = 0
    private var lpState: Float = 0
    private var phase: Float = 0
    private var chimePhase: Float = 0

    private func nextWhite() -> Float {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        let val = Float((seed >> 33) & 0x7FFFFFFF) / Float(0x7FFFFFFF)
        return val * 2.0 - 1.0
    }

    func nextSample(sampleRate: Float) -> Float {
        let white = nextWhite()
        // Paul Kellet-style warm pink noise filter
        b0 = 0.99765 * b0 + white * 0.0990460
        b1 = 0.96300 * b1 + white * 0.2965164
        b2 = 0.57000 * b2 + white * 1.0526913
        let pink = (b0 + b1 + b2 + white * 0.1848) * 0.14

        phase += 1.0 / sampleRate
        if phase > 1000 { phase -= 1000 }

        switch soundscapeIndex {
        case 0: // Rain: gentle filtered pink noise + soft stochastic droplets
            lpState = lpState * 0.72 + pink * 0.28
            let drop: Float = abs(white) > 0.996 ? (white * 0.14) : 0
            return (lpState * 0.75 + drop) * 0.85

        case 1: // Ocean Waves: slow 0.11 Hz wave swell LFO
            let swell = 0.35 + 0.65 * (0.5 + 0.5 * sin(2.0 * .pi * 0.11 * phase))
            lpState = lpState * 0.88 + pink * 0.12
            return lpState * swell * 1.25

        case 2: // Night Wind: slow drifting bandpass breeze
            let gust = 0.4 + 0.6 * (0.5 + 0.5 * sin(2.0 * .pi * 0.07 * phase))
            lpState = lpState * 0.94 + pink * 0.06
            return lpState * gust * 1.35

        case 3: // Soft White Noise: gently softened flat noise
            lpState = lpState * 0.45 + white * 0.09
            return lpState

        default: // Forest Breeze: warm earthy breeze + subtle harmonic pentatonic shimmer
            lpState = lpState * 0.90 + pink * 0.10
            chimePhase += 2.0 * .pi * 220.0 / sampleRate
            if chimePhase > 2.0 * .pi * 1000 { chimePhase -= 2.0 * .pi * 1000 }
            let shimmerEnv = max(0, sin(2.0 * .pi * 0.05 * phase)) * 0.025
            let tone = sin(chimePhase) * shimmerEnv
            return lpState * 0.95 + tone
        }
    }
}
