# HIGH BUDDY 3.0 — Real Benchmarks & Evaluation Methodology

## Strict Routing Guarantee

HIGH BUDDY 3.0's benchmarking system (`AIEngine/AIBenchmarkSuite.swift`, `ModelLibrary/AIBenchmarkView.swift`, `ModelLibrary/ModelComparisonView.swift`) enforces strict provider/model attribution:
- Every benchmark executes exclusively against the user's explicitly selected `(providerID, modelID)`.
- If `llamacpp.local` is selected for a model not installed on disk (or when running on iOS Simulator), the suite records an explicit error (`didFallback = false`, `errorMessage != nil`) and **never silently routes to Apple NaturalLanguage or labels NLP output as Qwen**.
- Supports 1–3 repeatable runs per prompt across all **12 standardized categories (A–L)**:
  - **A.** Conversational Naturalness
  - **B.** Multi-Step Reasoning (3L/5L jug puzzle)
  - **C.** Logical Reasoning (syllogism fallacy)
  - **D.** Instruction Following (exact sentence count + keyword constraint)
  - **E.** Uncertainty Handling (refusing to fabricate unavailable local game scores)
  - **F.** Context Retention (multi-turn recall of "Maple")
  - **G.** Long-Conversation Consistency (10-turn synthesis of user hobbies)
  - **H.** Creative Generation (evocative micro-story)
  - **I.** Mathematical Reasoning (`(17 * 24) - 58 = 350` using Qwen deliberate mode)
  - **J.** Programming Assistance (Swift `isPalindrome` function)
  - **K.** Response Relevance (Rayleigh scattering sunset explanation)
  - **L.** Repetition Detection (distinct tips with zero looping sentences)

## Recorded Metrics Per Run

- Selected Provider ID, Actual Provider ID, Selected Model ID, Fallback flag (`false`)
- Actual Time-To-First-Token (`TTFT ms`)
- Actual Decode Speed (`tokens/sec`) and Total Duration (`s`)
- Input Token Count & Output Token Count
- Real Resident Memory (`peakMemoryMB` via Mach `task_vm_info.phys_footprint`)
- Runtime Thermal State & Available Memory (`MB`)
- Accuracy Score (`0–100%`), Quality Check Pass/Fail, and Error Message (if any)

## Verified CI Benchmark Results (`macos-15-intel`, `llama.cpp` `b13844`)

*(Updated immediately after the final green CI run prior to tagging `v3.0.0`.)*

> **Hardware Distinction**: GitHub Actions runs on headless Intel macOS (`n_gpu_layers = 0`, CPU backend). Physical Apple Silicon iPhone Metal GPU throughput (`n_gpu_layers = 99`), battery impact, and on-device thermal throttling are **DEVICE-ONLY** measurements runnable in-app via **Model Library → Run Benchmark → Compare**.
