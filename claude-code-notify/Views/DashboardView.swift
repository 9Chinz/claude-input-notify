import SwiftUI

struct DashboardView: View {
    let sessions: [ClaudeSession]
    let isConnected: Bool

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView(
                        "No Sessions",
                        systemImage: "terminal",
                        description: Text("Claude Code sessions will appear when the daemon is running")
                    )
                } else {
                    List(sessions) { session in
                        SessionRowView(session: session)
                            .listRowBackground(
                                session.state == .waitingForInput || session.state == .errored
                                    ? session.state.tintColor
                                    : nil
                            )
                    }
                }
            }
            .navigationTitle("CC Watch")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isConnected ? .green : .red)
                            .frame(width: 8, height: 8)
                        Text(isConnected ? "Connected" : "Disconnected")
                            .font(.caption2)
                    }
                }
            }
        }
    }
}
