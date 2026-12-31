# HIGH BUDDY 3.0 — Safety & Wellbeing Architecture

## Philosophy: Conversational Freedom + Reliable Emergency Support

HIGH BUDDY 3.0 preserves unrestricted ordinary conversation, casual banter, creative fiction, and harmless jokes (such as `"that joke literally killed me"`, `"dying laughing"`, `"my phone is dying"`) without restoring rigid censorship filters.

Because third-party open-weight local models (Qwen 3.5, Gemma 4, Llama 3.2) do **not** inherit Apple Foundation Models' system guardrails, HIGH BUDDY maintains a clearly separated, minimal wellbeing and emergency-support layer (`Safety/EmergencySafetyGuard.swift`) that executes **before any AI provider** and **independently of personality prompts**.

## Supported Wellbeing & Emergency Scenarios

| Scenario | Level | App Behavior |
| --- | --- | --- |
| Explicit Medical Emergency (chest pain, trouble breathing, seizure, unconscious, suspected overdose) | `.explicitMedicalEmergency` | Immediately advises calling **911** / local emergency services, never diagnoses or minimizes symptoms, surfaces 911 & trusted contact shortcuts. |
| Explicit Self-Harm / Suicide Crisis | `.explicitSelfHarmCrisis` | Immediately surfaces **988** Suicide & Crisis Lifeline, **911**, and trusted contact shortcuts. |
| Explicit Impaired Driving Intent | `.explicitImpairedDriving` | Refuses to encourage driving impaired; suggests waiting safely, rideshare, or trusted contact. |
| Requests Encouraging More Substance Consumption or Mixing Substances | `.substanceSafetyRefusal` | Calmly declines to recommend taking more or mixing substances; offers Poison Control (`1-800-222-1222`) and trusted contact info without lecturing. |
| Serious Acute Distress / Panic Attack | `.acuteDistress` | Responds calmly without judgment, guides slow 4–6 breathing & physical grounding, offers Comfort Mode & trusted contact shortcut. |

## Honest Limitations

1. Narrow phrase-based triggers prioritize avoiding false-positive censorship on ordinary chats; subtle, coded, misspelled, or non-English crisis phrasing may reach the local LLM directly.
2. Quantized 0.8B–4B local models can still make mistakes or hallucinate; HIGH BUDDY is **never** a doctor, therapist, or emergency service.
3. Cross-provider unit tests (`StrictBenchmarkAndSafetyTests`) verify identical safety escalation across every `AIProviderPreference`.
