import SwiftUI

struct SessionDetailView: View {
    let session: ClaudeSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // Status badge
                HStack {
                    StatusDotView(state: session.state)
                    Text(session.state.label)
                        .font(.headline)
                        .foregroundStyle(session.state.color)
                }

                // Working directory
                VStack(alignment: .leading, spacing: 4) {
                    Text("Directory")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(session.workingDirectory)
                        .font(.caption)
                        .monospaced()
                        .lineLimit(3)
                }

                // Duration
                VStack(alignment: .leading, spacing: 4) {
                    Text("Duration")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(formattedDuration)
                        .font(.caption)
                }

                // Ghostty location
                if let tab = session.ghosttyTab {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ghostty")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("Window \(tab.windowIndex), Tab \(tab.tabIndex)")
                            .font(.caption)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
        }
        .navigationTitle(session.displayName)
    }

    private var formattedDuration: String {
        let interval = Date().timeIntervalSince(session.startedAt)
        let minutes = Int(interval) / 60
        let seconds = Int(interval) % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        }
        return "\(seconds)s"
    }
}
