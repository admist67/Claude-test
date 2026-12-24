import Foundation
import UserNotifications

/// Hands the planned reminders over to iOS.
@MainActor
final class Notifier {
    private var task: Task<Void, Never>?

    /// nil = the user has not been asked yet.
    func allowed() async -> Bool? {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: return nil
        case .denied: return false
        default: return true
        }
    }

    func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// How many lesson reminders iOS really holds, not how many we meant to plan.
    func pendingCount() async -> Int {
        await task?.value
        return await UNUserNotificationCenter.current().pendingNotificationRequests().filter { $0.identifier != "refresh" }.count
    }

    /// Replaces everything planned before. Calls in quick succession (typing a note) are merged into one.
    func plan(_ reminders: [Reminder]) {
        let previous = task
        previous?.cancel()
        task = Task {
            await previous?.value
            try? await Task.sleep(for: .milliseconds(300))
            if Task.isCancelled { return }
            let center = UNUserNotificationCenter.current()
            center.removeAllPendingNotificationRequests()
            for reminder in reminders {
                if Task.isCancelled { return }
                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.body
                content.sound = .default
                if let day = reminder.day { content.userInfo = ["day": day.n] }
                let when = Calendar.tutor.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fire)
                try? await center.add(UNNotificationRequest(
                    identifier: reminder.id, content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
            }
        }
    }
}
