import Foundation

enum SessionState: String, Codable, CaseIterable, Sendable {
    case running
    case waitingForInput
    case finished
    case errored
}

extension SessionState: Comparable {
    private var urgencyOrder: Int {
        switch self {
        case .waitingForInput: return 0
        case .errored: return 1
        case .running: return 2
        case .finished: return 3
        }
    }

    static func < (lhs: SessionState, rhs: SessionState) -> Bool {
        lhs.urgencyOrder < rhs.urgencyOrder
    }
}

struct ClaudeSession: Identifiable, Codable, Sendable, Equatable, Hashable {
    let id: String
    let pid: Int
    let workingDirectory: String
    var state: SessionState
    var startedAt: Date
    var lastUpdatedAt: Date
    var ghosttyTab: GhosttyLocation?

    var displayName: String {
        URL(fileURLWithPath: workingDirectory).lastPathComponent
    }

    private enum CodingKeys: String, CodingKey {
        case id, pid, workingDirectory, state, startedAt, lastUpdatedAt, ghosttyTab
    }
}

struct GhosttyLocation: Codable, Sendable, Equatable, Hashable {
    let windowIndex: Int
    let tabIndex: Int
}

struct RelayMessage: Codable, Sendable {
    let sessions: [ClaudeSession]
    let timestamp: Date
    let machineName: String
}
