import SwiftUI

public struct ModelConfigurationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var performanceMonitor: DevicePerformanceMonitor

    public init(store: PersistenceStore, performanceMonitor: DevicePerformanceMonitor) {
        self.store = store
        self.performanceMonitor = performanceMonitor
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Primary AI Provider", selection: $store.settings.providerPreference) {
                        ForEach(AIProviderPreference.allCases) { pref in
                            Text(pref.rawValue).tag(pref)
                        }
                    }
                } header: {
                    Text("Inference Engine")
                } footer: {
                    Text("Local LLM (llama.cpp + Metal) is the default primary provider. Apple Foundation Models and LiteRT-LM remain optional secondary providers.")
                }

                Section("Generation Parameters") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Temperature (Creativity)")
                            Spacer()
                            Text(String(format: "%.2f", store.settings.inferenceConfig.temperature))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $store.settings.inferenceConfig.temperature, in: 0.15...1.20, step: 0.05)
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Top-P (Nucleus)")
                            Spacer()
                            Text(String(format: "%.2f", store.settings.inferenceConfig.topP))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $store.settings.inferenceConfig.topP, in: 0.50...0.98, step: 0.02)
                    }

                    Stepper("Top-K: \(store.settings.inferenceConfig.topK)", value: $store.settings.inferenceConfig.topK, in: 10...100, step: 5)

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Repetition Penalty")
                            Spacer()
                            Text(String(format: "%.2f", store.settings.inferenceConfig.repetitionPenalty))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $store.settings.inferenceConfig.repetitionPenalty, in: 1.00...1.35, step: 0.02)
                    }

                    Stepper("Max Output Tokens: \(store.settings.inferenceConfig.maxTokens)", value: $store.settings.inferenceConfig.maxTokens, in: 128...1536, step: 64)

                    Picker("Context Window", selection: $store.settings.inferenceConfig.contextLength) {
                        Text("2,048 tokens (Low RAM)").tag(2048)
                        Text("4,096 tokens (Balanced)").tag(4096)
                        Text("8,192 tokens (High RAM)").tag(8192)
                    }
                }

                Section {
                    Picker("Reasoning Mode", selection: $store.settings.inferenceConfig.reasoningMode) {
                        ForEach(AIReasoningMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    Text(store.settings.inferenceConfig.reasoningMode.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Stepper("Thinking Budget: \(store.settings.inferenceConfig.thinkingTokenBudget) tok", value: $store.settings.inferenceConfig.thinkingTokenBudget, in: 64...768, step: 64)

                    Stepper("Generation Timeout: \(Int(store.settings.inferenceConfig.timeoutSeconds))s", value: $store.settings.inferenceConfig.timeoutSeconds, in: 15...180, step: 15)

                    Toggle("Structured Local Tool Calling", isOn: $store.settings.toolCallingEnabled)
                } header: {
                    Text("Qwen 3.5 Reasoning & Tools")
                } footer: {
                    Text("Deliberate mode lets Qwen 3.5 reason internally within your token budget without exposing raw thinking traces. Structured tools run only strictly allowlisted local actions.")
                }

                Section("Hardware & Lifecycle") {
                    Toggle("Metal GPU Acceleration", isOn: $store.settings.inferenceConfig.preferMetalAcceleration)
                    Toggle("Unload Model in Background", isOn: $store.settings.autoUnloadOnBackground)
                    Toggle("Streaming Voice Speech", isOn: $store.settings.streamingVoiceSpeechEnabled)

                    HStack {
                        Text("Current Process RAM")
                        Spacer()
                        Text("\(DevicePerformanceMonitor.currentProcessMemoryMB()) MB")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Recommended Max Context")
                        Spacer()
                        Text("\(performanceMonitor.capabilities.recommendedMaxContextLength) tokens")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Memory Warnings Observed")
                        Spacer()
                        Text("\(performanceMonitor.memoryWarningCount)")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button("Reset Generation Parameters to Defaults") {
                        store.settings.inferenceConfig = .default
                        store.settings.providerPreference = .llamaCppPrimary
                        store.settings.toolCallingEnabled = true
                    }
                }
            }
            .navigationTitle("Model Configuration")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
