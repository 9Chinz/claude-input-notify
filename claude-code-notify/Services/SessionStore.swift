import Foundation

@Observable
final class SessionStore {
    var sessions: [ClaudeSession] = []

    private let connectivityService: PhoneConnectivityService
    private var previousStates: [String: SessionState] = [:]

    init(connectivityService: PhoneConnectivityService) {
        self.connectivityService = connectivityService
    }

    func update(from newSessions: [ClaudeSession]) {
        guard hasStateChanged(newSessions) else { return }

        for session in newSessions {
            let previousState = previousStates[session.id]
            NotificationService.sendSessionNotification(session: session, previousState: previousState)
        }

        sessions = newSessions.sorted()
        connectivityService.sendSessionsToWatch(sessions)

        previousStates = Dictionary(
            uniqueKeysWithValues: newSessions.map { ($0.id, $0.state) }
        )
    }

    private func hasStateChanged(_ newSessions: [ClaudeSession]) -> Bool {
        if newSessions.count != previousStates.count { return true }
        for session in newSessions {
            if previousStates[session.id] != session.state { return true }
        }
        return false
    }
}

extension Array where Element == ClaudeSession {
    func sorted() -> [ClaudeSession] {
        sorted { $0.state < $1.state }
    }
}
