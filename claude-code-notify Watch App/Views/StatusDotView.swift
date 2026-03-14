import SwiftUI

struct StatusDotView: View {
    let state: SessionState
    @State private var isPulsing = false

    var body: some View {
        Circle()
            .fill(state.color)
            .frame(width: 10, height: 10)
            .opacity(isPulsing ? 0.4 : 1.0)
            .animation(
                state == .waitingForInput
                    ? .easeInOut(duration: 0.8).repeatForever(autoreverses: true)
                    : .default,
                value: isPulsing
            )
            .onAppear {
                if state == .waitingForInput {
                    isPulsing = true
                }
            }
            .onChange(of: state) {
                isPulsing = state == .waitingForInput
            }
    }
}
