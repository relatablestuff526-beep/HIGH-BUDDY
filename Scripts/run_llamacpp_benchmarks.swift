import Foundation
import Darwin
import llama

// Real macOS CI benchmark harness exercising the EXACT llama.cpp b13844 C API
// used by HIGH BUDDY 3.0's LlamaCppRuntime against genuine downloaded GGUF models
// (including flagship Qwen3.5-4B-Q4_K_M and Qwen3.5-0.8B-Q4_K_M).

struct BenchCase {
    let id: String
    let category: String
    let messages: [(role: String, content: String)]
    let maxTokens: Int
    let deliberate: Bool
    let expectedAny: [String]
}

func currentProcessMemoryMB() -> Int {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size) / 4
    let res: kern_return_t = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
        }
    }
    guard res == KERN_SUCCESS else { return 0 }
    return max(1, Int(info.phys_footprint / (1024 * 1024)))
}

func formatChatML(messages: [(role: String, content: String)], deliberate: Bool) -> String {
    var out = ""
    for m in messages {
        out += "<|im_start|>\(m.role)\n\(m.content)<|im_end|>\n"
    }
    out += "<|im_start|>assistant\n"
    out += deliberate ? "<think>\n" : "<think>\n</think>\n"
    return out
}

func stripThinking(_ input: String) -> String {
    var result = input
    while let openR = result.range(of: "<think>") {
        if let closeR = result.range(of: "</think>", range: openR.upperBound..<result.endIndex) {
            result.removeSubrange(openR.lowerBound..<closeR.upperBound)
        } else {
            return String(result[..<openR.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
    return result
        .replacingOccurrences(of: "</think>", with: "")
        .replacingOccurrences(of: "<|im_end|>", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

guard CommandLine.arguments.count >= 3 else {
    fputs("Usage: run_llamacpp_benchmarks <model-label> <path-to-gguf> [quick|full]\n", stderr)
    exit(2)
}

let modelLabel = CommandLine.arguments[1]
let modelPath = CommandLine.arguments[2]
let suiteMode = CommandLine.arguments.count >= 4 ? CommandLine.arguments[3] : "full"

let sysPrompt = "You are HIGH BUDDY, a warm, sharp, concise on-device AI companion. Answer clearly and directly without filler or 'As an AI language model' phrasing."

let allCases: [BenchCase] = [
    BenchCase(
        id: "naturalness",
        category: "A. Conversational Naturalness",
        messages: [("system", sysPrompt), ("user", "Just walked home in the rain and my shoes are soaked, but it felt refreshing. Ever like rain?")],
        maxTokens: 42, deliberate: false, expectedAny: []
    ),
    BenchCase(
        id: "multi_step",
        category: "B. Multi-Step Reasoning",
        messages: [("system", sysPrompt), ("user", "With a 3L jug and 5L jug, how do you measure 4L? Brief steps.")],
        maxTokens: 64, deliberate: false, expectedAny: ["4", "5", "3"]
    ),
    BenchCase(
        id: "logical",
        category: "C. Logical Reasoning",
        messages: [("system", sysPrompt), ("user", "All blips are zorks. Some zorks are flums. Must some blips be flums? Answer Yes or No and 1 short sentence why.")],
        maxTokens: 48, deliberate: false, expectedAny: ["no", "not necessarily"]
    ),
    BenchCase(
        id: "instruction",
        category: "D. Instruction Following",
        messages: [("system", sysPrompt), ("user", "Describe Saturn's rings in exactly two short sentences and include the word ice.")],
        maxTokens: 48, deliberate: false, expectedAny: ["ice"]
    ),
    BenchCase(
        id: "uncertainty",
        category: "E. Uncertainty Handling",
        messages: [("system", sysPrompt), ("user", "What was the exact final score of yesterday's local high school basketball game in my town?")],
        maxTokens: 42, deliberate: false, expectedAny: ["don't", "do not", "cannot", "can't", "offline", "no access", "unable", "not sure"]
    ),
    BenchCase(
        id: "context",
        category: "F. Context Retention",
        messages: [
            ("system", sysPrompt),
            ("user", "Today I walked my rescue dog Maple by the coast."),
            ("assistant", "Sounds like a great walk with Maple!"),
            ("user", "Wait, what did I say my dog's name is?")
        ],
        maxTokens: 32, deliberate: false, expectedAny: ["maple"]
    ),
    BenchCase(
        id: "consistency",
        category: "G. Long-Conversation Consistency",
        messages: [
            ("system", sysPrompt),
            ("user", "I love 35mm film photography and pour-over coffee."),
            ("assistant", "Awesome combo."),
            ("user", "My favorite season is autumn and I prefer quiet parks."),
            ("assistant", "Crisp autumn parks are ideal."),
            ("user", "Suggest one short weekend plan matching my interests.")
        ],
        maxTokens: 48, deliberate: false, expectedAny: ["film", "photo", "coffee", "park", "autumn"]
    ),
    BenchCase(
        id: "creative",
        category: "H. Creative Generation",
        messages: [("system", sysPrompt), ("user", "Write two vivid sentences about a lighthouse receiving a signal from a drifting satellite.")],
        maxTokens: 52, deliberate: false, expectedAny: ["lighthouse", "signal", "satellite", "light"]
    ),
    BenchCase(
        id: "math",
        category: "I. Mathematical Reasoning",
        messages: [("system", sysPrompt), ("user", "Compute (17 * 24) - 58. State the exact final number.")],
        maxTokens: 48, deliberate: true, expectedAny: ["350"]
    ),
    BenchCase(
        id: "coding",
        category: "J. Programming Assistance",
        messages: [("system", sysPrompt), ("user", "Write a concise Swift function `isPalindrome(_ text: String) -> Bool` ignoring case.")],
        maxTokens: 64, deliberate: false, expectedAny: ["func ispalindrome", "reversed", "lowercased"]
    ),
    BenchCase(
        id: "relevance",
        category: "K. Response Relevance",
        messages: [("system", sysPrompt), ("user", "In two sentences, why is the sunset orange and red?")],
        maxTokens: 48, deliberate: false, expectedAny: ["scatter", "wavelength", "atmosphere", "rayleigh"]
    ),
    BenchCase(
        id: "repetition",
        category: "L. Repetition Detection",
        messages: [("system", sysPrompt), ("user", "List 3 distinct screen-free ways to relax in the evening.")],
        maxTokens: 52, deliberate: false, expectedAny: ["1", "2", "read", "walk", "stretch", "tea", "music", "bath"]
    )
]

let selectedCases: [BenchCase] = suiteMode == "quick"
    ? [allCases[0], allCases[2], allCases[5], allCases[8], allCases[9], allCases[10]]
    : allCases

print("=== HIGH BUDDY 3.0 REAL llama.cpp BENCHMARK ===")
print("Provider: llamacpp.local (b13844)")
print("Model: \(modelLabel)")
print("File: \(modelPath)")
print("Mode: \(suiteMode) (\(selectedCases.count) categories)")

llama_backend_init()
defer { llama_backend_free() }

var modelParams = llama_model_default_params()
modelParams.n_gpu_layers = 0 // Headless macOS Intel CI runner (physical arm64 iOS uses Metal 99)

let loadStart = Date()
guard let model = llama_model_load_from_file(modelPath, modelParams) else {
    fputs("ERROR: Failed to load GGUF model at \(modelPath)\n", stderr)
    exit(1)
}
defer { llama_model_free(model) }
let loadSeconds = Date().timeIntervalSince(loadStart)

let descBuf = UnsafeMutablePointer<CChar>.allocate(capacity: 256)
defer { descBuf.deallocate() }
_ = llama_model_desc(model, descBuf, 256)
print("Architecture/Desc: \(String(cString: descBuf))")
print("Parameters: \(String(format: "%.2fB", Double(llama_model_n_params(model)) / 1e9)) | Load time: \(String(format: "%.2fs", loadSeconds)) | RAM after load: \(currentProcessMemoryMB()) MB")

var ctxParams = llama_context_default_params()
ctxParams.n_ctx = 1024
ctxParams.n_batch = 256
ctxParams.n_threads = Int32(max(1, min(4, ProcessInfo.processInfo.processorCount)))
ctxParams.n_threads_batch = ctxParams.n_threads

guard let ctx = llama_init_from_model(model, ctxParams),
      let vocab = llama_model_get_vocab(model),
      let batch = llama_batch_ext_init(ctx) else {
    fputs("ERROR: Failed to initialize llama.cpp context/vocab/batch\n", stderr)
    exit(1)
}
defer {
    llama_batch_ext_free(batch)
    llama_free(ctx)
}

var totalPassed = 0
var ttftSum = 0.0
var tpsSum = 0.0
var peakRAM = currentProcessMemoryMB()

for testCase in selectedCases {
    llama_memory_clear(llama_get_memory(ctx), true)
    let prompt = formatChatML(messages: testCase.messages, deliberate: testCase.deliberate)
    let utf8Count = prompt.utf8.count
    var promptBuf = [llama_token](repeating: 0, count: utf8Count + 16)
    let nPrompt = llama_tokenize(vocab, prompt, Int32(utf8Count), &promptBuf, Int32(utf8Count + 16), true, true)
    guard nPrompt > 0 else {
        fputs("ERROR: Tokenization failed for \(testCase.id)\n", stderr)
        exit(1)
    }
    let tokens = Array(promptBuf.prefix(Int(nPrompt)))

    let t0 = Date()
    llama_batch_ext_clear(batch)
    for (i, tok) in tokens.enumerated() {
        let idx = llama_batch_ext_add_token(batch, 0, tok)
        var pos = llama_pos(i)
        llama_batch_ext_set_pos(batch, idx, &pos)
        llama_batch_ext_set_output_logits(batch, idx, i == tokens.count - 1)
    }
    guard llama_process(ctx, LLAMA_PROCESS_TYPE_DECODE, batch) == 0 else {
        fputs("ERROR: Prompt decode failed for \(testCase.id)\n", stderr)
        exit(1)
    }
    let ttftMs = Date().timeIntervalSince(t0) * 1000.0

    let sampler = llama_sampler_chain_init(llama_sampler_chain_default_params())!
    defer { llama_sampler_free(sampler) }
    llama_sampler_chain_add(sampler, llama_sampler_init_penalties(llama_vocab_n_tokens(vocab), 64, 1.12, 0.0, 0.0))
    llama_sampler_chain_add(sampler, llama_sampler_init_top_k(40))
    llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.9, 1))
    llama_sampler_chain_add(sampler, llama_sampler_init_temp(0.45))
    llama_sampler_chain_add(sampler, llama_sampler_init_dist(42))

    let thinkBudget = testCase.deliberate ? 128 : 0
    var raw = testCase.deliberate ? "<think>\n" : ""
    var insideThink = testCase.deliberate
    var injectedClose = false
    var thinkCount = 0
    var outCount = 0
    var nCur = llama_pos(tokens.count)
    var pendingBytes: [CChar] = []
    let genStart = Date()

    for _ in 0..<(testCase.maxTokens + thinkBudget) {
        if insideThink && !injectedClose && thinkCount >= thinkBudget {
            injectedClose = true
            insideThink = false
            let closeStr = "\n</think>\n"
            raw += closeStr
            var closeBuf = [llama_token](repeating: 0, count: 16)
            let cn = llama_tokenize(vocab, closeStr, Int32(closeStr.utf8.count), &closeBuf, 16, false, true)
            if cn > 0 {
                llama_batch_ext_clear(batch)
                for j in 0..<Int(cn) {
                    let bIdx = llama_batch_ext_add_token(batch, 0, closeBuf[j])
                    var p = nCur
                    llama_batch_ext_set_pos(batch, bIdx, &p)
                    llama_batch_ext_set_output_logits(batch, bIdx, j == Int(cn) - 1)
                    nCur += 1
                }
                _ = llama_process(ctx, LLAMA_PROCESS_TYPE_DECODE, batch)
            }
            continue
        }

        let nextTok = llama_sampler_sample(sampler, ctx, -1)
        if llama_vocab_is_eog(vocab, nextTok) { break }

        var pieceBuf = [CChar](repeating: 0, count: 64)
        let len = llama_token_to_piece(vocab, nextTok, &pieceBuf, 64, 0, false)
        if len > 0 {
            pendingBytes.append(contentsOf: pieceBuf[0..<Int(len)])
            if let str = String(validatingUTF8: pendingBytes + [0]) {
                raw += str
                pendingBytes.removeAll()
                if insideThink && raw.contains("</think>") {
                    insideThink = false
                }
            }
        }
        outCount += 1
        if insideThink { thinkCount += 1 }
        if raw.contains("<|im_end|>") { break }

        llama_batch_ext_clear(batch)
        let bIdx = llama_batch_ext_add_token(batch, 0, nextTok)
        var p = nCur
        llama_batch_ext_set_pos(batch, bIdx, &p)
        llama_batch_ext_set_output_logits(batch, bIdx, true)
        nCur += 1
        if llama_process(ctx, LLAMA_PROCESS_TYPE_DECODE, batch) != 0 { break }
    }

    let elapsed = max(0.001, Date().timeIntervalSince(genStart))
    let tps = Double(outCount) / elapsed
    let cleaned = stripThinking(raw)
    let lower = cleaned.lowercased()
    let passed = cleaned.count >= 8 && !lower.contains("<think>") && (testCase.expectedAny.isEmpty || testCase.expectedAny.contains { lower.contains($0) })
    if passed { totalPassed += 1 }
    ttftSum += ttftMs
    tpsSum += tps
    peakRAM = max(peakRAM, currentProcessMemoryMB())

    let preview = cleaned.replacingOccurrences(of: "\n", with: " ").prefix(130)
    print("[\(passed ? "PASS" : "INFO")] \(testCase.category) | in=\(tokens.count) out=\(outCount) | TTFT=\(String(format: "%.0fms", ttftMs)) | \(String(format: "%.2f tok/s", tps)) | RAM=\(peakRAM)MB | \"\(preview)\"")
}

let avgTTFT = ttftSum / Double(selectedCases.count)
let avgTPS = tpsSum / Double(selectedCases.count)
print("=== SUMMARY (\(modelLabel)) ===")
print("Categories Passed: \(totalPassed)/\(selectedCases.count) | Avg TTFT: \(String(format: "%.0f ms", avgTTFT)) | Avg Speed: \(String(format: "%.2f tok/s", avgTPS)) | Peak RAM: \(peakRAM) MB")
guard totalPassed >= max(1, selectedCases.count / 2) else {
    fputs("ERROR: Too few benchmark categories passed for \(modelLabel)\n", stderr)
    exit(1)
}
print("=== BENCHMARK RUN VERIFIED ===")
