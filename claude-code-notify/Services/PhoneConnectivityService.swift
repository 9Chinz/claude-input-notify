import Foundation
import WatchConnectivity

final class PhoneConnectivityService: NSObject, @unchecked Sendable {
    private let session: WCSession
    private let encoder = JSONEncoder()

    override init() {
        self.session = WCSession.default
        super.init()
        if WCSession.isSupported() {
            session.delegate = self
            session.activate()
        }
    }

    func sendSessionsToWatch(_ sessions: [ClaudeSession]) {
        guard WCSession.isSupported(), session.activationState == .activated else { return }
        guard let data = try? encoder.encode(sessions) else { return }

        let payload: [String: Any] = [
            WCKeys.sessionsData: data,
            WCKeys.timestamp: Date().timeIntervalSince1970
        ]

        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil) { [weak self] _ in
                // Fallback to transferUserInfo if sendMessage fails
                self?.session.transferUserInfo(payload)
            }
        } else {
            session.transferUserInfo(payload)
        }
    }
}

extension PhoneConnectivityService: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
