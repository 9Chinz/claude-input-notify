import Foundation
import UserNotifications

@Observable
final class WatchSessionStore {
    var sessions: [ClaudeSession] = []

    private var previousStates: [String: SessionState] = [:]
    private let hapticManager = HapticManager()

    init() {
        loadFromStorage()
        requestNotificationPermission()
    }

    func update(_ newSessions: [ClaudeSession]) {
        var changed = false
        for session in newSessions {
            if let previousState = previousStates[session.id], previousState != session.state {
                hapticManager.play(for: session.state)
                sendNotification(for: session)
                changed = true
            } else if previousStates[session.id] == nil {
                changed = true
            }
        }
        if !changed && newSessions.count == previousStates.count { return }

        sessions = newSessions.sorted { $0.state < $1.state }
        previousStates = Dictionary(
            uniqueKeysWithValues: newSessions.map { ($0.id, $0.state) }
        )
        saveToStorage()
    }

    private func sendNotification(for session: ClaudeSession) {
        let content = UNMutableNotificationContent()

        switch session.state {
        case .waitingForInput:
            content.title = "\(session.displayName) needs input"
            content.body = "Claude Code is waiting for your response"
        case .finished:
            content.title = "\(session.displayName) finished"
            content.body = "Claude Code session completed"
        case .errored:
            content.title = "\(session.displayName) errored"
            content.body = "Claude Code session exited with an error"
        case .running:
            return
        }

        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "watch-\(session.id)-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func saveToStorage() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: "cachedSessions")
        }
    }

    private func loadFromStorage() {
        guard let data = UserDefaults.standard.data(forKey: "cachedSessions"),
              let cached = try? JSONDecoder().decode([ClaudeSession].self, from: data) else {
            return
        }
        sessions = cached
        previousStates = Dictionary(
            uniqueKeysWithValues: cached.map { ($0.id, $0.state) }
        )
    }
}
