import UserNotifications

enum TimerWarning {
    static let minutes = 5
    static let id = "pomodoro.warning"

    static func send(after delay: TimeInterval? = nil) {
        let content = UNMutableNotificationContent()
        content.title = "Pomodoro"
        content.body = "\(minutes) minutes left"
        content.sound = .default
        let trigger = delay.map { UNTimeIntervalNotificationTrigger(timeInterval: $0, repeats: false) }
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        )
    }
}
