import Foundation
import UserNotifications

struct NotificationService {
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func sendSessionNotification(session: ClaudeSession, previousState: SessionState?) {
        // Only notify on transitions to actionable states
        guard previousState != nil, previousState != session.state else { return }

        let alertOnWaiting = UserDefaults.standard.object(forKey: "alertOnWaiting") as? Bool ?? true
        let alertOnFinished = UserDefaults.standard.object(forKey: "alertOnFinished") as? Bool ?? true
        let alertOnErrored = UserDefaults.standard.object(forKey: "alertOnErrored") as? Bool ?? true

        switch session.state {
        case .waitingForInput where alertOnWaiting:
            send(
                title: "\(session.displayName) needs input",
                body: "Claude Code is waiting for your response",
                id: session.id
            )
        case .finished where alertOnFinished:
            send(
                title: "\(session.displayName) finished",
                body: "Claude Code session completed",
                id: session.id
            )
        case .errored where alertOnErrored:
            send(
                title: "\(session.displayName) errored",
                body: "Claude Code session exited with an error",
                id: session.id
            )
        default:
            break
        }
    }

    private static func send(title: String, body: String, id: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "session-\(id)-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil // Deliver immediately
        )
        UNUserNotificationCenter.current().add(request)
    }
}
