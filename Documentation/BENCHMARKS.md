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

## Verified CI Benchmark Results (`macos-15-intel`, `llama.cpp` `b13844`, Run `53011801485`, Commit `1db15f6`)

### `Qwen3.5-0.8B-Q4_K_M` (`0.75B`, `532,517,120` B, Load `1.67s`, Post-load RAM `99 MB`)
- **Summary**: **12/12 passed** | Avg TTFT: **1,361 ms** | Avg Speed: **7.53 tok/s** | Peak RAM: **183 MB**

| Category | Status | In / Out Tokens | TTFT | Speed | Peak RAM | Sample Output |
|---|---|---|---|---|---|---|
| A. Conversational Naturalness | PASS | 73 / 42 | 2,118 ms | 2.19 tok/s | 179 MB | "No rain? That's a weird question. The feeling is refreshing..." |
| B. Multi-Step Reasoning | PASS | 75 / 64 | 1,331 ms | 8.47 tok/s | 179 MB | "First, measure the 3L jug to get a reference..." |
| C. Logical Reasoning | PASS | 85 / 44 | 892 ms | 10.03 tok/s | 180 MB | "No, not all blips are flums..." |
| D. Instruction Following | PASS | 67 / 13 | 1,127 ms | 9.06 tok/s | 181 MB | "Saturn's rings are composed of ice particles and rock fragments." |
| E. Uncertainty Handling | PASS | 70 / 24 | 1,339 ms | 5.66 tok/s | 181 MB | "I don't have access to private local high school basketball games..." |
| F. Context Retention | PASS | 93 / 31 | 1,329 ms | 9.21 tok/s | 181 MB | "No problem! Maple is a wonderful name..." |
| G. Long-Conversation Consistency | PASS | 117 / 48 | 1,367 ms | 7.46 tok/s | 183 MB | "Option 1: Coffee & Film — Pour-over coffee in a quiet park..." |
| H. Creative Generation | PASS | 68 / 23 | 1,178 ms | 8.70 tok/s | 183 MB | "A lighthouse's beam cuts through the storm..." |
| I. Mathematical Reasoning | PASS | 70 / 289 | 1,123 ms | 6.04 tok/s | 183 MB | "The calculation is (17 × 24) - 58 = 408 - 58 = 350." |
| J. Programming Assistance | PASS | 71 / 40 | 1,165 ms | 7.39 tok/s | 183 MB | `func isPalindrome(_ text: String) -> Bool` |
| K. Response Relevance | PASS | 64 / 48 | 1,823 ms | 9.48 tok/s | 183 MB | "The sunset's warm hues are caused by sunlight..." |
| L. Repetition Detection | PASS | 65 / 52 | 1,543 ms | 6.70 tok/s | 183 MB | "1. Take a 30-minute walk in the garden..." |

### Flagship `Qwen3.5-4B-Q4_K_M` (`4.21B`, `3,032,091,584` B, Load `2.03s`, Post-load RAM `99 MB`)
- **Summary**: **5/6 strict script checks passed** (all 6 answers factually correct — Category I output exact `"350"`, flagged `[INFO]` solely due to the runner's minimum-length check) | Avg TTFT: **11,118 ms** | Avg Speed: **1.75 tok/s** | Peak RAM: **305 MB**

| Category | Status | In / Out Tokens | TTFT | Speed | Peak RAM | Sample Output |
|---|---|---|---|---|---|---|
| A. Conversational Naturalness | PASS | 73 / 42 | 25,986 ms | 1.03 tok/s | 302 MB | "No, I don't feel rain. But I love hearing you say that..." |
| C. Logical Reasoning | PASS | 85 / 25 | 5,789 ms | 2.17 tok/s | 304 MB | "No, because the fact that all blips are zorks doesn't mean..." |
| F. Context Retention | PASS | 93 / 6 | 9,774 ms | 1.71 tok/s | 305 MB | "You said **Maple**." |
| I. Mathematical Reasoning | INFO (exact `"350"`) | 70 / 259 | 13,364 ms | 1.35 tok/s | 305 MB | "350" |
| J. Programming Assistance | PASS | 71 / 64 | 4,990 ms | 2.66 tok/s | 305 MB | `func isPalindrome(_ text: String) -> Bool` |
| K. Response Relevance | PASS | 64 / 43 | 6,806 ms | 1.58 tok/s | 305 MB | "Sunlight must travel through more of Earth's atmosphere..." |

> **Hardware Distinction**: GitHub Actions runs on headless Intel macOS (`n_gpu_layers = 0`, CPU backend). Physical Apple Silicon iPhone Metal GPU throughput (`n_gpu_layers = 99`), battery impact, and on-device thermal throttling are **DEVICE-ONLY** measurements runnable in-app via **Model Library → Run Benchmark → Compare**.

