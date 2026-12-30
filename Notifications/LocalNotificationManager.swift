import Foundation
import UserNotifications

@MainActor
public final class LocalNotificationManager: ObservableObject {
    public static let shared = LocalNotificationManager()

    @Published public private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published public private(set) var hydrationReminderScheduled: Bool = false

    private let hydrationIdentifier = "com.highbuddy.reminder.hydration"
    private let sessionCheckInIdentifier = "com.highbuddy.reminder.session_checkin"

    private init() {
        Task { await refreshStatus() }
    }

    public func refreshStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        hydrationReminderScheduled = pending.contains { $0.identifier == hydrationIdentifier }
    }

    public func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            await refreshStatus()
            return granted
        } catch {
            return false
        }
    }

    /// Schedules a gentle one-time or repeating hydration reminder (minimum 15 minutes to avoid overwhelm).
    public func scheduleHydrationReminder(inMinutes minutes: Int = 30, repeats: Bool = false) async -> Bool {
        let clampedMinutes = max(15, min(minutes, 180))
        if authorizationStatus != .authorized {
            let granted = await requestPermission()
            guard granted else { return false }
        }

        let content = UNMutableNotificationContent()
        content.title = "Gentle Water Check-In"
        content.body = "Take a slow sip of water and unclench your shoulders whenever you're ready."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(clampedMinutes * 60),
            repeats: repeats
        )
        let request = UNNotificationRequest(identifier: hydrationIdentifier, content: content, trigger: trigger)

        do {
            try await UNUserNotificationCenter.current().add(request)
            hydrationReminderScheduled = true
            return true
        } catch {
            return false
        }
    }

    public func scheduleSessionCheckIn(inMinutes minutes: Int = 45) async -> Bool {
        let clampedMinutes = max(15, min(minutes, 240))
        if authorizationStatus != .authorized {
            let granted = await requestPermission()
            guard granted else { return false }
        }

        let content = UNMutableNotificationContent()
        content.title = "Friendly Check-In from HIGH BUDDY"
        content.body = "Just checking how you're feeling. Open Comfort Mode or log a quick note anytime."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(clampedMinutes * 60),
            repeats: false
        )
        let request = UNNotificationRequest(identifier: sessionCheckInIdentifier, content: content, trigger: trigger)

        do {
            try await UNUserNotificationCenter.current().add(request)
            return true
        } catch {
            return false
        }
    }

    public func cancelAllReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [hydrationIdentifier, sessionCheckInIdentifier]
        )
        hydrationReminderScheduled = false
    }
}
