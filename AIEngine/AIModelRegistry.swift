import Foundation

public enum ModelChatTemplateStyle: String, Codable, Sendable {
    case chatML      // Qwen3.5 / Qwen2.5 (<|im_start|>...<|im_end|>)
    case gemma       // Gemma 4 (<start_of_turn>...<end_of_turn>)
    case llama3      // Llama 3.2 (<|start_header_id|>...<|eot_id|>)
}

public enum ModelRuntimeFamily: String, Codable, Sendable {
    case llamaCpp = "llama.cpp (Metal)"
    case liteRT = "LiteRT-LM"
    case appleFoundation = "Apple Foundation Models"
}

public struct AIModelDescriptor: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let family: String
    public let parameterCount: String
    public let quantization: String
    public let architecture: String
    public let license: String
    public let description: String
    public let fileName: String
    public let downloadURL: URL
    public let sourceRepository: String
    public let expectedSizeBytes: UInt64
    public let estimatedMemoryBytes: UInt64
    /// Pinned SHA-256 hex digest verified from the official Hugging Face LFS object metadata.
    public let expectedSHA256: String?
    public let maxContextLength: Int
    public let chatTemplate: ModelChatTemplateStyle
    public let runtime: ModelRuntimeFamily
    public let isFlagshipPrimary: Bool
    public let isBundledCandidate: Bool
    public let supportsThinkingSuppress: Bool
    public let supportsDeliberateThinking: Bool
    public let supportsStructuredTools: Bool

    public var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: Int64(expectedSizeBytes), countStyle: .file)
    }

    public var formattedRAM: String {
        String(format: "~%.1f GB RAM", Double(estimatedMemoryBytes) / 1_073_741_824.0)
    }
}

/// Verified catalog of open-weight, iOS-compatible GGUF models for HIGH BUDDY 3.0.
/// Every model lists its exact Hugging Face provenance, byte size, and pinned LFS SHA-256 digest.
public enum AIModelRegistry {
    public static let flagshipModelID = "qwen3.5-4b-q4km"
    public static let bundledStarterModelID = "qwen3.5-2b-q4km"

    public static let catalog: [AIModelDescriptor] = [
        AIModelDescriptor(
            id: "qwen3.5-4b-q4km",
            name: "Qwen 3.5 4B Instruct (Flagship)",
            family: "Alibaba Qwen 3.5",
            parameterCount: "4.2B",
            quantization: "Q4_K_M GGUF",
            architecture: "Hybrid Gated DeltaNet + Gated Attention (3:1, 32 layers, qwen35)",
            license: "Apache 2.0",
            description: "HIGH BUDDY 3.0 flagship primary model. Excels at multi-step reasoning, coding, math, structured tool calling, and warm natural dialogue with automatic fast/deliberate thinking modes. Recommended for 8 GB+ iPhones.",
            fileName: "Qwen3.5-4B-Q4_K_M.gguf",
            downloadURL: URL(string: "https://huggingface.co/ggml-org/Qwen3.5-4B-GGUF/resolve/main/Qwen3.5-4B-Q4_K_M.gguf")!,
            sourceRepository: "ggml-org/Qwen3.5-4B-GGUF (from Qwen/Qwen3.5-4B)",
            expectedSizeBytes: 3_032_091_584,
            estimatedMemoryBytes: 3_758_096_384, // ~3.5 GB runtime
            expectedSHA256: "217002fa8008ef4fc6d548353a3aebef055a96e6ff8e0e2c0953ef8254a89c14",
            maxContextLength: 8192,
            chatTemplate: .chatML,
            runtime: .llamaCpp,
            isFlagshipPrimary: true,
            isBundledCandidate: false,
            supportsThinkingSuppress: true,
            supportsDeliberateThinking: true,
            supportsStructuredTools: true
        ),
        AIModelDescriptor(
            id: "qwen3.5-2b-q4km",
            name: "Qwen 3.5 2B Instruct (Balanced)",
            family: "Alibaba Qwen 3.5",
            parameterCount: "2.0B",
            quantization: "Q4_K_M GGUF",
            architecture: "Hybrid Gated DeltaNet + Gated Attention (3:1, qwen35)",
            license: "Apache 2.0",
            description: "Fast, expressive Qwen 3.5 model with low memory and thermal footprint. Ideal for 6 GB iPhones or faster voice conversations while preserving Qwen 3.5 thinking modes.",
            fileName: "Qwen3.5-2B-Q4_K_M.gguf",
            downloadURL: URL(string: "https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/resolve/main/Qwen3.5-2B-Q4_K_M.gguf")!,
            sourceRepository: "unsloth/Qwen3.5-2B-GGUF (from Qwen/Qwen3.5-2B)",
            expectedSizeBytes: 1_280_835_840,
            estimatedMemoryBytes: 2_040_109_465, // ~1.9 GB runtime
            expectedSHA256: "aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223",
            maxContextLength: 8192,
            chatTemplate: .chatML,
            runtime: .llamaCpp,
            isFlagshipPrimary: false,
            isBundledCandidate: true,
            supportsThinkingSuppress: true,
            supportsDeliberateThinking: true,
            supportsStructuredTools: true
        ),
        AIModelDescriptor(
            id: "qwen3.5-0.8b-q4km",
            name: "Qwen 3.5 0.8B (Ultra-Light)",
            family: "Alibaba Qwen 3.5",
            parameterCount: "0.8B",
            quantization: "Q4_K_M GGUF",
            architecture: "Hybrid Gated DeltaNet + Gated Attention (qwen35)",
            license: "Apache 2.0",
            description: "Featherweight Qwen 3.5 variant for 4–6 GB iPhones, ultra-fast voice latency, and minimal battery draw.",
            fileName: "Qwen3.5-0.8B-Q4_K_M.gguf",
            downloadURL: URL(string: "https://huggingface.co/unsloth/Qwen3.5-0.8B-GGUF/resolve/main/Qwen3.5-0.8B-Q4_K_M.gguf")!,
            sourceRepository: "unsloth/Qwen3.5-0.8B-GGUF (from Qwen/Qwen3.5-0.8B)",
            expectedSizeBytes: 532_517_120,
            estimatedMemoryBytes: 966_367_641, // ~0.9 GB runtime
            expectedSHA256: "bd258782e35f7f458f8aced1adc053e6e92e89bc735ba3be89d38a06121dc517",
            maxContextLength: 4096,
            chatTemplate: .chatML,
            runtime: .llamaCpp,
            isFlagshipPrimary: false,
            isBundledCandidate: false,
            supportsThinkingSuppress: true,
            supportsDeliberateThinking: true,
            supportsStructuredTools: false
        ),
        AIModelDescriptor(
            id: "gemma-4-e2b-q4km",
            name: "Gemma 4 E2B Instruct",
            family: "Google Gemma 4",
            parameterCount: "2.3B effective (5B total w/ PLE)",
            quantization: "Q4_K_M GGUF",
            architecture: "Gemma 4 Edge Per-Layer Embeddings (gemma4)",
            license: "Gemma Terms of Use",
            description: "Google's Gemma 4 edge-tuned conversational model with strong instruction following, rich prose, and low unjustified refusals. Best on 8 GB+ RAM devices.",
            fileName: "gemma-4-E2B-it-Q4_K_M.gguf",
            downloadURL: URL(string: "https://huggingface.co/unsloth/gemma-4-E2B-it-GGUF/resolve/main/gemma-4-E2B-it-Q4_K_M.gguf")!,
            sourceRepository: "unsloth/gemma-4-E2B-it-GGUF (from google/gemma-4-E2B-it)",
            expectedSizeBytes: 3_106_738_272,
            estimatedMemoryBytes: 3_865_470_566, // ~3.6 GB runtime
            expectedSHA256: "740185b21d22ceb83a11c3aa62ad5842ef32c70f6096d756bbee85a1e4ec34b8",
            maxContextLength: 8192,
            chatTemplate: .gemma,
            runtime: .llamaCpp,
            isFlagshipPrimary: false,
            isBundledCandidate: false,
            supportsThinkingSuppress: false,
            supportsDeliberateThinking: false,
            supportsStructuredTools: true
        ),
        AIModelDescriptor(
            id: "llama-3.2-3b-q4km",
            name: "Llama 3.2 3B Instruct",
            family: "Meta Llama 3.2",
            parameterCount: "3.2B",
            quantization: "Q4_K_M GGUF",
            architecture: "Llama 3.2 Grouped-Query Attention (28 layers)",
            license: "Llama 3.2 Community License",
            description: "Battle-tested Meta Llama 3.2 3B model optimized for mobile chat, crisp banter, and fast Metal decoding on 6 GB+ iPhones.",
            fileName: "Llama-3.2-3B-Instruct-Q4_K_M.gguf",
            downloadURL: URL(string: "https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF/resolve/main/Llama-3.2-3B-Instruct-Q4_K_M.gguf")!,
            sourceRepository: "bartowski/Llama-3.2-3B-Instruct-GGUF (from meta-llama/Llama-3.2-3B-Instruct)",
            expectedSizeBytes: 2_019_377_696,
            estimatedMemoryBytes: 2_791_728_742, // ~2.6 GB runtime
            expectedSHA256: "6c1a2b41161032677be168d354123594c0e6e67d2b9227c84f296ad037c728ff",
            maxContextLength: 8192,
            chatTemplate: .llama3,
            runtime: .llamaCpp,
            isFlagshipPrimary: false,
            isBundledCandidate: false,
            supportsThinkingSuppress: false,
            supportsDeliberateThinking: false,
            supportsStructuredTools: true
        )
    ]

    public static func descriptor(for id: String) -> AIModelDescriptor? {
        catalog.first { $0.id == id }
    }

    public static func descriptor(matchingFileName fileName: String) -> AIModelDescriptor? {
        catalog.first { $0.fileName.lowercased() == fileName.lowercased() }
    }
}
