import Foundation

/// Coordinates active streaming generation, prevents overlapping/duplicate requests,
/// and supports clean mid-stream cancellation.
@MainActor
public final class AIStreamingManager: ObservableObject {
    @Published public private(set) var isStreaming: Bool = false
    @Published public private(set) var currentPartialText: String = ""
    @Published public private(set) var currentSource: ResponseSource = .localLLM
    @Published public private(set) var isModelThinkingInternally: Bool = false
    @Published public private(set) var lastMetrics: AIGenerationMetrics?

    private var activeTask: Task<Void, Never>?
    private var cancelProviderCallback: (() async -> Void)?

    public init() {}

    public func beginStream(source: ResponseSource, cancelHandler: @escaping () async -> Void) -> Bool {
        guard !isStreaming else { return false }
        isStreaming = true
        currentPartialText = ""
        currentSource = source
        isModelThinkingInternally = false
        cancelProviderCallback = cancelHandler
        return true
    }

    public func updatePartial(text: String, source: ResponseSource, isThinking: Bool = false) {
        guard isStreaming else { return }
        currentSource = source
        isModelThinkingInternally = isThinking
        if !text.isEmpty {
            currentPartialText = text
        }
    }

    public func finishStream(metrics: AIGenerationMetrics? = nil) {
        isStreaming = false
        currentPartialText = ""
        isModelThinkingInternally = false
        cancelProviderCallback = nil
        activeTask = nil
        if let metrics {
            lastMetrics = metrics
        }
    }

    public func attachTask(_ task: Task<Void, Never>) {
        activeTask = task
    }

    public func cancel() {
        activeTask?.cancel()
        activeTask = nil
        let callback = cancelProviderCallback
        cancelProviderCallback = nil
        isStreaming = false
        isModelThinkingInternally = false
        if let callback {
            Task { await callback() }
        }
    }
}
