import Foundation

enum SessionState: String, Codable, CaseIterable, Sendable {
    case running
    case waitingForInput
    case finished
    case errored
}

struct ClaudeSession: Identifiable, Codable, Sendable {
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

struct GhosttyLocation: Codable, Sendable {
    let windowIndex: Int
    let tabIndex: Int
}

struct RelayMessage: Codable, Sendable {
    let sessions: [ClaudeSession]
    let timestamp: Date
    let machineName: String
}
