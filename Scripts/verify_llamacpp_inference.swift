import Foundation
import llama

// Standalone macOS CI verification harness exercising the EXACT llama.cpp b13844 C API
// used by HIGH BUDDY's LlamaCppRuntime on iOS against a real downloaded Qwen3.5 GGUF model.

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: verify_llamacpp_inference <path-to-gguf>\n", stderr)
    exit(2)
}

let modelPath = CommandLine.arguments[1]
print("=== HIGH BUDDY 2.0 Real llama.cpp Inference Verification ===")
print("Model: \(modelPath)")

llama_backend_init()
defer { llama_backend_free() }

var modelParams = llama_model_default_params()
modelParams.n_gpu_layers = 0 // CPU execution on headless Intel CI runner; iOS arm64 uses Metal (99)

guard let model = llama_model_load_from_file(modelPath, modelParams) else {
    fputs("ERROR: llama_model_load_from_file failed for \(modelPath)\n", stderr)
    exit(1)
}
defer { llama_model_free(model) }

let descBuf = UnsafeMutablePointer<CChar>.allocate(capacity: 256)
defer { descBuf.deallocate() }
_ = llama_model_desc(model, descBuf, 256)
print("Loaded model desc: \(String(cString: descBuf))")
print("Model params: \(String(format: "%.2fB", Double(llama_model_n_params(model)) / 1e9))")

var ctxParams = llama_context_default_params()
ctxParams.n_ctx = 1024
ctxParams.n_batch = 256
ctxParams.n_threads = Int32(max(1, min(4, ProcessInfo.processInfo.processorCount)))
ctxParams.n_threads_batch = ctxParams.n_threads

guard let ctx = llama_init_from_model(model, ctxParams) else {
    fputs("ERROR: llama_init_from_model failed\n", stderr)
    exit(1)
}
defer { llama_free(ctx) }

guard let vocab = llama_model_get_vocab(model) else {
    fputs("ERROR: llama_model_get_vocab failed\n", stderr)
    exit(1)
}

guard let batch = llama_batch_ext_init(ctx) else {
    fputs("ERROR: llama_batch_ext_init failed\n", stderr)
    exit(1)
}
defer { llama_batch_ext_free(batch) }

let prompt = "<|im_start|>system\nYou are HIGH BUDDY, a warm, witty, concise friend.<|im_end|>\n<|im_start|>user\nSay hello in one friendly sentence and name one cool planet.<|im_end|>\n<|im_start|>assistant\n<think>\n</think>\n"

let utf8 = Array(prompt.utf8)
let maxPromptTokens = utf8.count + 8
var promptTokens = [llama_token](repeating: 0, count: maxPromptTokens)
let tokenCount = llama_tokenize(vocab, prompt, Int32(utf8.count), &promptTokens, Int32(maxPromptTokens), true, true)
guard tokenCount > 0 else {
    fputs("ERROR: llama_tokenize failed (\(tokenCount))\n", stderr)
    exit(1)
}
let tokens = Array(promptTokens.prefix(Int(tokenCount)))
print("Prompt tokens: \(tokens.count)")

llama_batch_ext_clear(batch)
for (i, tok) in tokens.enumerated() {
    let idx = llama_batch_ext_add_token(batch, 0, tok)
    var pos = llama_pos(i)
    llama_batch_ext_set_pos(batch, idx, &pos)
    llama_batch_ext_set_output_logits(batch, idx, i == tokens.count - 1)
}

let t0 = Date()
guard llama_process(ctx, LLAMA_PROCESS_TYPE_DECODE, batch) == 0 else {
    fputs("ERROR: prompt llama_process failed\n", stderr)
    exit(1)
}
let ttftMs = Date().timeIntervalSince(t0) * 1000.0

let chainParams = llama_sampler_chain_default_params()
guard let sampler = llama_sampler_chain_init(chainParams) else {
    fputs("ERROR: llama_sampler_chain_init failed\n", stderr)
    exit(1)
}
defer { llama_sampler_free(sampler) }

llama_sampler_chain_add(sampler, llama_sampler_init_penalties(llama_vocab_n_tokens(vocab), 64, 1.12, 0.0, 0.0))
llama_sampler_chain_add(sampler, llama_sampler_init_top_k(40))
llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.9, 1))
llama_sampler_chain_add(sampler, llama_sampler_init_temp(0.65))
llama_sampler_chain_add(sampler, llama_sampler_init_dist(42))

var generated = ""
var generatedCount = 0
var nCur = llama_pos(tokens.count)
var pendingBytes: [CChar] = []
let genStart = Date()

for _ in 0..<48 {
    let nextTok = llama_sampler_sample(sampler, ctx, -1)
    if llama_vocab_is_eog(vocab, nextTok) {
        break
    }

    var pieceBuf = [CChar](repeating: 0, count: 64)
    let len = llama_token_to_piece(vocab, nextTok, &pieceBuf, 64, 0, false)
    if len > 0 {
        pendingBytes.append(contentsOf: pieceBuf[0..<Int(len)])
        if let str = String(validatingUTF8: pendingBytes + [0]) {
            generated += str
            pendingBytes.removeAll()
        }
    }

    generatedCount += 1
    if generated.contains("<|im_end|>") {
        break
    }

    llama_batch_ext_clear(batch)
    let idx = llama_batch_ext_add_token(batch, 0, nextTok)
    var pos = nCur
    llama_batch_ext_set_pos(batch, idx, &pos)
    llama_batch_ext_set_output_logits(batch, idx, true)
    nCur += 1

    if llama_process(ctx, LLAMA_PROCESS_TYPE_DECODE, batch) != 0 {
        fputs("ERROR: decode llama_process failed at step \(generatedCount)\n", stderr)
        exit(1)
    }
}

let genElapsed = max(0.001, Date().timeIntervalSince(genStart))
let tps = Double(generatedCount) / genElapsed
let cleaned = generated.replacingOccurrences(of: "<|im_end|>", with: "").trimmingCharacters(in: .whitespacesAndNewlines)

print("TTFT: \(String(format: "%.1f ms", ttftMs))")
print("Generated \(generatedCount) tokens in \(String(format: "%.2f s", genElapsed)) (\(String(format: "%.2f tok/s", tps)))")
print("Output: \(cleaned)")

guard generatedCount >= 4 && !cleaned.isEmpty else {
    fputs("ERROR: Model failed to generate non-empty text\n", stderr)
    exit(1)
}

// Verify KV cache clear works cleanly
llama_memory_clear(llama_get_memory(ctx), true)
print("=== VERIFICATION PASSED ===")
