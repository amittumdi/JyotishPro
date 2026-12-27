import SwiftUI
import UserNotifications

/// One rated day. Stored only on this device.
struct DayEntry: Codable {
    var rating: Int // 0 hard, 1 mixed, 2 good
    var forecast: Int
    var note: String
}

enum DayJournal {
    static func key(_ profile: UUID, _ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%@|%04d-%02d-%02d", profile.uuidString, c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func decode(_ data: Data) -> [String: DayEntry] {
        (try? JSONDecoder().decode([String: DayEntry].self, from: data)) ?? [:]
    }

    /// Asks permission, then schedules or removes a daily reminder at 21:00.
    static func setReminder(_ on: Bool) {
        let centre = UNUserNotificationCenter.current()
        centre.removePendingNotificationRequests(withIdentifiers: ["rateDay"])
        guard on else { return }
        centre.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "How was your day?"
            content.body = "Rate it in JyotishPro. It takes five seconds."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 21), repeats: true)
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "rateDay", content: content, trigger: trigger))
        }
    }
}
