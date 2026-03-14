import SwiftUI

struct SessionListView: View {
    let sessions: [ClaudeSession]

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView(
                        "No Sessions",
                        systemImage: "terminal",
                        description: Text("Claude Code sessions will appear here")
                    )
                } else {
                    List(sessions) { session in
                        NavigationLink(value: session.id) {
                            SessionRowView(session: session)
                        }
                    }
                    .navigationDestination(for: String.self) { sessionID in
                        if let session = sessions.first(where: { $0.id == sessionID }) {
                            SessionDetailView(session: session)
                        }
                    }
                }
            }
            .navigationTitle("CC Watch")
        }
    }
}
