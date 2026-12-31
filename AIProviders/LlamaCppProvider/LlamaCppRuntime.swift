import Foundation
#if canImport(llama)
import llama
#endif

public enum LlamaCppRuntimeError: LocalizedError, Sendable {
    case frameworkUnavailableOnTarget
    case modelFileNotFound(String)
    case failedToLoadModel(String)
    case failedToCreateContext
    case tokenizationFailed
    case decodeFailed(Int32)
    case generationTimedOut(Double)
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .frameworkUnavailableOnTarget:
            return "llama.cpp native Metal XCFramework is compiled for physical iOS arm64 devices (upstream XCFramework omits iOS Simulator slices)."
        case .modelFileNotFound(let path):
            return "Model file not found at \(path)."
        case .failedToLoadModel(let name):
            return "Failed to load GGUF model \(name). Check available device RAM or re-download the file."
        case .failedToCreateContext:
            return "Failed to allocate KV cache context for the selected context length."
        case .tokenizationFailed:
            return "Failed to tokenize conversation prompt."
        case .decodeFailed(let code):
            return "llama.cpp decode failed with status \(code)."
        case .generationTimedOut(let seconds):
            return "Local generation timed out after \(Int(seconds)) seconds."
        case .cancelled:
            return "Generation cancelled."
        }
    }
}

/// Thread-safe actor managing the native llama.cpp C-API lifecycle, Metal GPU offloading,
/// KV cache management, Qwen 3.5 fast/deliberate thinking budgets, streaming token decoding,
/// timeout enforcement, real memory measurement, cancellation, and clean unloading.
public actor LlamaCppRuntime {
    private let responseProcessor = AIResponseProcessor()
    private var cancelRequested = false

    #if canImport(llama)
    private var backendInitialized = false
    private var model: OpaquePointer?
    private var context: OpaquePointer?
    private var vocab: OpaquePointer?
    private var batch: OpaquePointer?
    private var loadedModelID: String?
    private var loadedPath: String?
    private var loadedContextLength: Int = 0
    private var loadedUsesMetal: Bool = false
    #endif

    public init() {}

    public static var isNativeRuntimeCompiled: Bool {
        #if canImport(llama)
        return true
        #else
        return false
        #endif
    }

    public func isModelLoaded(modelID: String) -> Bool {
        #if canImport(llama)
        return loadedModelID == modelID && model != nil && context != nil
        #else
        return false
        #endif
    }

    public func requestCancellation() {
        cancelRequested = true
    }

    public func loadModel(
        descriptor: AIModelDescriptor,
        fileURL: URL,
        config: AIInferenceConfiguration,
        capabilities: DeviceCapabilities,
        onProgress: (@Sendable (Double) async -> Void)? = nil
    ) async throws -> (memoryMB: Int, usesMetal: Bool) {
        #if canImport(llama)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw LlamaCppRuntimeError.modelFileNotFound(fileURL.path)
        }

        let adapted = config.adapted(for: capabilities)
        if loadedModelID == descriptor.id,
           loadedPath == fileURL.path,
           loadedContextLength == adapted.contextLength,
           model != nil,
           context != nil {
            let memMB = max(DevicePerformanceMonitor.currentProcessMemoryMB(), Int(llama_model_size(model) / (1024 * 1024)))
            await onProgress?(1.0)
            return (memMB, loadedUsesMetal)
        }

        await onProgress?(0.10)
        unloadModel()

        if !backendInitialized {
            llama_backend_init()
            backendInitialized = true
        }

        await onProgress?(0.25)
        var modelParams = llama_model_default_params()
        let useMetal = adapted.preferMetalAcceleration && capabilities.supportsMetal
        modelParams.n_gpu_layers = useMetal ? 99 : 0

        guard let loadedModel = llama_model_load_from_file(fileURL.path, modelParams) else {
            throw LlamaCppRuntimeError.failedToLoadModel(descriptor.name)
        }

        await onProgress?(0.75)
        var ctxParams = llama_context_default_params()
        ctxParams.n_ctx = UInt32(min(adapted.contextLength, descriptor.maxContextLength))
        ctxParams.n_batch = 512
        let threads = Int32(adapted.maxThreadsOverride ?? capabilities.recommendedInferenceThreads)
        ctxParams.n_threads = threads
        ctxParams.n_threads_batch = threads
        ctxParams.offload_kqv = useMetal

        guard let loadedCtx = llama_init_from_model(loadedModel, ctxParams) else {
            llama_model_free(loadedModel)
            throw LlamaCppRuntimeError.failedToCreateContext
        }

        guard let loadedVocab = llama_model_get_vocab(loadedModel),
              let loadedBatch = llama_batch_ext_init(loadedCtx) else {
            llama_free(loadedCtx)
            llama_model_free(loadedModel)
            throw LlamaCppRuntimeError.failedToCreateContext
        }

        self.model = loadedModel
        self.context = loadedCtx
        self.vocab = loadedVocab
        self.batch = loadedBatch
        self.loadedModelID = descriptor.id
        self.loadedPath = fileURL.path
        self.loadedContextLength = adapted.contextLength
        self.loadedUsesMetal = useMetal

        await onProgress?(1.0)
        let memMB = max(DevicePerformanceMonitor.currentProcessMemoryMB(), Int(llama_model_size(loadedModel) / (1024 * 1024)))
        return (memMB, useMetal)
        #else
        throw LlamaCppRuntimeError.frameworkUnavailableOnTarget
        #endif
    }

    public func unloadModel() {
        cancelRequested = true
        #if canImport(llama)
        if let batch {
            llama_batch_ext_free(batch)
            self.batch = nil
        }
        if let context {
            llama_free(context)
            self.context = nil
        }
        if let model {
            llama_model_free(model)
            self.model = nil
        }
        self.vocab = nil
        self.loadedModelID = nil
        self.loadedPath = nil
        self.loadedContextLength = 0
        self.loadedUsesMetal = false
        #endif
    }

    public func clearKVCache() {
        #if canImport(llama)
        if let context {
            llama_memory_clear(llama_get_memory(context), true)
        }
        #endif
    }

    /// Formats messages into the model's exact chat template (ChatML / Gemma / Llama 3).
    /// Supports both Qwen 3.5 fast mode (`<think>\n</think>\n`) and deliberate reasoning mode (`<think>\n`).
    public nonisolated static func formatPrompt(
        messages: [(role: String, content: String)],
        template: ModelChatTemplateStyle,
        suppressThinking: Bool,
        enableDeliberateThinking: Bool = false
    ) -> String {
        switch template {
        case .chatML:
            var out = ""
            for msg in messages {
                out += "<|im_start|>\(msg.role)\n\(msg.content)<|im_end|>\n"
            }
            out += "<|im_start|>assistant\n"
            if enableDeliberateThinking {
                // Qwen 3.5 deliberate reasoning mode: lets model think cleanly inside budget before answering
                out += "<think>\n"
            } else if suppressThinking {
                // Qwen 3.5 fast mode: direct crisp response without hidden CoT latency
                out += "<think>\n</think>\n"
            }
            return out

        case .gemma:
            var systemPrefix = ""
            var out = ""
            for msg in messages {
                if msg.role == "system" {
                    systemPrefix = msg.content + "\n\n"
                    continue
                }
                let gemmaRole = msg.role == "assistant" ? "model" : "user"
                let body = (gemmaRole == "user" && !systemPrefix.isEmpty) ? (systemPrefix + msg.content) : msg.content
                if gemmaRole == "user" { systemPrefix = "" }
                out += "<start_of_turn>\(gemmaRole)\n\(body)<end_of_turn>\n"
            }
            out += "<start_of_turn>model\n"
            return out

        case .llama3:
            var out = "<|begin_of_text|>"
            for msg in messages {
                out += "<|start_header_id|>\(msg.role)<|end_header_id|>\n\n\(msg.content)<|eot_id|>"
            }
            out += "<|start_header_id|>assistant<|end_header_id|>\n\n"
            return out
        }
    }

    public func generate(
        descriptor: AIModelDescriptor,
        messages: [(role: String, content: String)],
        config: AIInferenceConfiguration,
        useDeliberateReasoning: Bool = false,
        onPartial: (@Sendable (String, Bool) async -> Void)?
    ) async throws -> (text: String, metrics: AIGenerationMetrics) {
        #if canImport(llama)
        guard let context, let vocab, let batch else {
            throw LlamaCppRuntimeError.failedToCreateContext
        }

        cancelRequested = false
        llama_memory_clear(llama_get_memory(context), true)

        let deliberateActive = useDeliberateReasoning && descriptor.supportsDeliberateThinking
        let prompt = Self.formatPrompt(
            messages: messages,
            template: descriptor.chatTemplate,
            suppressThinking: descriptor.supportsThinkingSuppress && !deliberateActive,
            enableDeliberateThinking: deliberateActive
        )

        let promptTokens = try tokenize(prompt, vocab: vocab)
        let nCtx = Int(llama_n_ctx(context))
        let totalTokenBudget = config.maxTokens + (deliberateActive ? config.thinkingTokenBudget : 0)
        let maxPromptLen = max(128, nCtx - min(totalTokenBudget, nCtx / 2) - 16)
        let safePromptTokens = promptTokens.count > maxPromptLen
            ? Array(promptTokens.suffix(maxPromptLen))
            : promptTokens

        let totalStart = Date()
        var peakMemoryMB = DevicePerformanceMonitor.currentProcessMemoryMB()

        // Evaluate prompt in batches of up to 512 tokens
        let chunkSize = 512
        var offset = 0
        while offset < safePromptTokens.count {
            if cancelRequested || Task.isCancelled {
                throw LlamaCppRuntimeError.cancelled
            }
            if Date().timeIntervalSince(totalStart) > config.timeoutSeconds {
                throw LlamaCppRuntimeError.generationTimedOut(config.timeoutSeconds)
            }
            let end = min(offset + chunkSize, safePromptTokens.count)
            llama_batch_ext_clear(batch)
            for i in offset..<end {
                let idx = llama_batch_ext_add_token(batch, 0, safePromptTokens[i])
                var pos = llama_pos(i)
                llama_batch_ext_set_pos(batch, idx, &pos)
                llama_batch_ext_set_output_logits(batch, idx, i == safePromptTokens.count - 1)
            }
            let status = llama_process(context, LLAMA_PROCESS_TYPE_DECODE, batch)
            if status != 0 {
                throw LlamaCppRuntimeError.decodeFailed(status)
            }
            offset = end
        }

        let ttftMs = Date().timeIntervalSince(totalStart) * 1000.0
        peakMemoryMB = max(peakMemoryMB, DevicePerformanceMonitor.currentProcessMemoryMB())

        // Configure sampler chain: penalties -> top_k -> top_p -> temp -> dist
        let chainParams = llama_sampler_chain_default_params()
        guard let sampler = llama_sampler_chain_init(chainParams) else {
            throw LlamaCppRuntimeError.failedToCreateContext
        }
        defer { llama_sampler_free(sampler) }

        let vocabSize = llama_vocab_n_tokens(vocab)
        llama_sampler_chain_add(sampler, llama_sampler_init_penalties(vocabSize, 64, config.repetitionPenalty, 0.0, 0.0))
        llama_sampler_chain_add(sampler, llama_sampler_init_top_k(Int32(config.topK)))
        llama_sampler_chain_add(sampler, llama_sampler_init_top_p(config.topP, 1))
        llama_sampler_chain_add(sampler, llama_sampler_init_temp(config.temperature))
        llama_sampler_chain_add(sampler, llama_sampler_init_dist(UInt32.random(in: 1...UInt32.max)))

        // If deliberate mode opened `<think>\n` in the prompt, mirror it in accumulatedRaw so AIResponseProcessor strips the hidden trace cleanly
        var accumulatedRaw = deliberateActive ? "<think>\n" : ""
        var pendingUTF8: [CChar] = []
        var generatedTokens = 0
        var reasoningTokensUsed = 0
        var insideThinking = deliberateActive
        var injectedThinkClose = false
        var nCur = llama_pos(safePromptTokens.count)
        let decodeStart = Date()
        var lastStreamEmit = Date.distantPast

        for _ in 0..<totalTokenBudget {
            if cancelRequested || Task.isCancelled {
                break
            }
            if Date().timeIntervalSince(totalStart) > config.timeoutSeconds {
                if generatedTokens == 0 {
                    throw LlamaCppRuntimeError.generationTimedOut(config.timeoutSeconds)
                }
                break
            }

            // Enforce thinking budget so deliberate reasoning never consumes the entire response window
            if insideThinking && !injectedThinkClose && reasoningTokensUsed >= config.thinkingTokenBudget {
                injectedThinkClose = true
                insideThinking = false
                let closeStr = "\n</think>\n"
                accumulatedRaw += closeStr
                if let closeTokens = try? tokenize(closeStr, vocab: vocab, addSpecial: false), !closeTokens.isEmpty {
                    llama_batch_ext_clear(batch)
                    for (idxOffset, tok) in closeTokens.enumerated() {
                        let bIdx = llama_batch_ext_add_token(batch, 0, tok)
                        var pos = nCur
                        llama_batch_ext_set_pos(batch, bIdx, &pos)
                        llama_batch_ext_set_output_logits(batch, bIdx, idxOffset == closeTokens.count - 1)
                        nCur += 1
                    }
                    _ = llama_process(context, LLAMA_PROCESS_TYPE_DECODE, batch)
                }
                continue
            }

            let nextToken = llama_sampler_sample(sampler, context, -1)
            if llama_vocab_is_eog(vocab, nextToken) {
                break
            }

            let pieceChars = tokenToPiece(nextToken, vocab: vocab)
            pendingUTF8.append(contentsOf: pieceChars)
            if let validPiece = String(validatingUTF8: pendingUTF8 + [0]) {
                accumulatedRaw += validPiece
                pendingUTF8.removeAll()
                if insideThinking && accumulatedRaw.contains("</think>") {
                    insideThinking = false
                }
            }

            generatedTokens += 1
            if insideThinking {
                reasoningTokensUsed += 1
            }

            if generatedTokens % 32 == 0 {
                peakMemoryMB = max(peakMemoryMB, DevicePerformanceMonitor.currentProcessMemoryMB())
            }

            let processed = responseProcessor.processStreamingChunk(accumulatedRaw, stopSequences: config.stopSequences)
            if processed.hitStopSequence {
                if let onPartial {
                    await onPartial(processed.visibleText, false)
                }
                break
            }

            // Throttle UI stream callbacks (~25 Hz) so SwiftUI stays 60–120fps responsive
            let now = Date()
            if let onPartial, now.timeIntervalSince(lastStreamEmit) >= 0.04 {
                lastStreamEmit = now
                await onPartial(processed.visibleText, processed.isInsideThinking)
            }

            if Int(nCur) + 1 >= nCtx {
                break
            }

            llama_batch_ext_clear(batch)
            let idx = llama_batch_ext_add_token(batch, 0, nextToken)
            var pos = nCur
            llama_batch_ext_set_pos(batch, idx, &pos)
            llama_batch_ext_set_output_logits(batch, idx, true)
            nCur += 1

            let stepStatus = llama_process(context, LLAMA_PROCESS_TYPE_DECODE, batch)
            if stepStatus != 0 {
                throw LlamaCppRuntimeError.decodeFailed(stepStatus)
            }
        }

        let totalSeconds = max(0.001, Date().timeIntervalSince(totalStart))
        let decodeSeconds = max(0.001, Date().timeIntervalSince(decodeStart))
        let tps = Double(generatedTokens) / decodeSeconds
        peakMemoryMB = max(peakMemoryMB, DevicePerformanceMonitor.currentProcessMemoryMB())
        let finalText = responseProcessor.finalizeResponse(accumulatedRaw, stopSequences: config.stopSequences)

        let metrics = AIGenerationMetrics(
            providerID: "llamacpp.local",
            modelID: descriptor.id,
            promptTokens: safePromptTokens.count,
            generatedTokens: generatedTokens,
            timeToFirstTokenMs: ttftMs,
            totalDurationSeconds: totalSeconds,
            tokensPerSecond: tps,
            usedMetal: loadedUsesMetal,
            peakMemoryMB: peakMemoryMB,
            usedDeliberateReasoning: deliberateActive,
            reasoningTokensUsed: reasoningTokensUsed
        )
        return (finalText, metrics)
        #else
        throw LlamaCppRuntimeError.frameworkUnavailableOnTarget
        #endif
    }

    #if canImport(llama)
    private func tokenize(_ text: String, vocab: OpaquePointer, addSpecial: Bool = true) throws -> [llama_token] {
        let utf8Count = text.utf8.count
        let capacity = utf8Count + 16
        var buffer = [llama_token](repeating: 0, count: capacity)
        let count = llama_tokenize(vocab, text, Int32(utf8Count), &buffer, Int32(capacity), addSpecial, true)
        guard count > 0 else {
            throw LlamaCppRuntimeError.tokenizationFailed
        }
        return Array(buffer.prefix(Int(count)))
    }

    private func tokenToPiece(_ token: llama_token, vocab: OpaquePointer) -> [CChar] {
        var small = [CChar](repeating: 0, count: 16)
        let written = llama_token_to_piece(vocab, token, &small, 16, 0, false)
        if written >= 0 {
            return Array(small.prefix(Int(written)))
        }
        let needed = Int(-written)
        var large = [CChar](repeating: 0, count: needed)
        let retry = llama_token_to_piece(vocab, token, &large, Int32(needed), 0, false)
        return retry > 0 ? Array(large.prefix(Int(retry))) : []
    }
    #endif
}
