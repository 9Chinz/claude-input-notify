import SwiftUI

struct SessionRowView: View {
    let session: ClaudeSession

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(session.state.color)
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text(session.displayName)
                    .font(.headline)

                Text(session.workingDirectory)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(session.state.label)
                    .font(.caption)
                    .foregroundStyle(session.state.color)

                Text(formattedDuration)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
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
