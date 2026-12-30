import Foundation
import Combine

/// Optional, private, user-controlled session tracker.
/// Never encourages consumption or optimizes dosing — focuses solely on mindful reflection, duration, mood check-ins, and personal notes.
@MainActor
public final class SessionManager: ObservableObject {
    @Published public private(set) var activeSession: CompanionSession?
    @Published public private(set) var elapsedSeconds: TimeInterval = 0

    public let store: PersistenceStore
    private var timerTask: Task<Void, Never>?

    public init(store: PersistenceStore) {
        self.store = store
        self.activeSession = store.sessions.first { $0.isActive }
        if activeSession != nil {
            startElapsedTicker()
        }
    }

    public func startSession(mood: SessionMoodCheckIn, hydrationReminder: Bool) {
        guard store.settings.sessionTrackingEnabled else { return }
        if activeSession != nil {
            endActiveSession()
        }
        let session = CompanionSession(
            startedAt: Date(),
            endedAt: nil,
            moodCheckIn: mood,
            notes: "",
            hydrationReminderEnabled: hydrationReminder,
            summary: ""
        )
        activeSession = session
        store.saveSession(session)
        store.recordActivity(title: "Started Relax Session", category: "Session", sfSymbol: "clock.fill")
        startElapsedTicker()

        if hydrationReminder {
            Task { _ = await LocalNotificationManager.shared.scheduleHydrationReminder(inMinutes: 30) }
        }
    }

    public func updateActiveSession(mood: SessionMoodCheckIn? = nil, notes: String? = nil) {
        guard var current = activeSession else { return }
        if let mood { current.moodCheckIn = mood }
        if let notes { current.notes = notes }
        activeSession = current
        store.saveSession(current)
    }

    public func endActiveSession() {
        guard var current = activeSession else { return }
        let now = Date()
        current.endedAt = now
        let duration = DateFormatting.durationString(current.durationSeconds)
        current.summary = "Mood: \(current.moodCheckIn.rawValue) • Duration: \(duration)"
        store.saveSession(current)
        activeSession = nil
        stopElapsedTicker()
        LocalNotificationManager.shared.cancelAllReminders()
    }

    public func deleteSession(id: UUID) {
        if activeSession?.id == id {
            activeSession = nil
            stopElapsedTicker()
        }
        store.deleteSession(id: id)
    }

    private func startElapsedTicker() {
        stopElapsedTicker()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                await MainActor.run {
                    if let active = self?.activeSession {
                        self?.elapsedSeconds = Date().timeIntervalSince(active.startedAt)
                    }
                }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    private func stopElapsedTicker() {
        timerTask?.cancel()
        timerTask = nil
        elapsedSeconds = 0
    }
}
