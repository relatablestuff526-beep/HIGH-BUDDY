# HIGH BUDDY 3.0 — 3-Layer Local Memory System

HIGH BUDDY stores all memory strictly on-device with transparent inspection and explicit user control (`Memory/MemoryManager.swift`, `Memory/MemoryCenterView.swift`, `AIEngine/AIContextManager.swift`).

## The Three Memory Layers

1. **Short-Term Memory**:
   - Token-budgeted sliding window of recent conversation turns (`AIContextManager`).
   - Live active topic extraction (`MemoryManager.activeTopics`) and current interaction mode (Normal vs. Comfort Mode).
   - Automatic compression/summarization of older turns whenever a long thread approaches `contextLength - maxResponseTokens`.
2. **Session Memory**:
   - Ephemeral context notes and rolling session summaries (`MemoryManager.sessionMemories`, `MemoryManager.sessionSummary`) maintained during the active hangout.
   - Cleared on demand or when wiping local data.
3. **Long-Term Persistent Memory**:
   - Stored in local SwiftData (`MemoryItemEntity`) so approved memories survive app restarts.
   - Organized by category: `Preferences`, `Interests`, `Companion Style`, `Life & Context`, and `Projects & Goals`.

## Privacy, Honesty & Safeguards

- **User Approval Required**: Candidate preferences detected in chat are queued in `pendingSuggestions` and **never silently persisted** until the user taps **Approve** in Memory Center.
- **Sensitive Data Blocking**: `MemoryManager.containsSensitivePersonalData(_:)` blocks passwords, passcodes, SSNs, 12+ digit card numbers, API keys, bank routing/account info, and medical/passport numbers from both session and persistent memory.
- **Duplicate Prevention**: Exact-match and ≥78% keyword Jaccard overlap checks prevent redundant entries.
- **Relevance-Based Retrieval & Honest Inspection**: `retrieveRelevantMemories(for:)` scores items by keyword overlap against the current message (never dumping every saved memory into every prompt) and stores the exact injected items in `lastSuppliedMemories`, inspectable in **Memory Center → Active Context Inspection**. The system prompt explicitly instructs the model never to claim it remembers details not supplied in context.
