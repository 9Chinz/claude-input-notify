import Foundation
import WatchConnectivity

final class WatchConnectivityService: NSObject, @unchecked Sendable {
    var onSessionsReceived: (([ClaudeSession]) -> Void)?

    private let session: WCSession
    private let decoder = JSONDecoder()

    override init() {
        self.session = WCSession.default
        super.init()
        session.delegate = self
        session.activate()
    }

    private func handlePayload(_ payload: [String: Any]) {
        guard let data = payload[WCKeys.sessionsData] as? Data,
              let sessions = try? decoder.decode([ClaudeSession].self, from: data) else {
            return
        }
        onSessionsReceived?(sessions)
    }
}

extension WatchConnectivityService: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handlePayload(message)
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        handlePayload(userInfo)
    }
}
