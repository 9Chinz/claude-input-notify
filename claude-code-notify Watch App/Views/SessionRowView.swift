import SwiftUI

struct SessionRowView: View {
    let session: ClaudeSession

    var body: some View {
        HStack(spacing: 8) {
            StatusDotView(state: session.state)

            VStack(alignment: .leading, spacing: 2) {
                Text(session.displayName)
                    .font(.headline)
                    .lineLimit(1)

                Text(session.state.label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
        .listRowBackground(
            isActionable ? session.state.tintColor : nil
        )
    }

    private var isActionable: Bool {
        session.state == .waitingForInput || session.state == .errored
    }
}
