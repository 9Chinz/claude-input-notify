#if os(watchOS)
import WatchKit
#endif

struct HapticManager {
    func play(for state: SessionState) {
        #if os(watchOS)
        switch state {
        case .waitingForInput:
            playWaiting()
        case .finished:
            WKInterfaceDevice.current().play(.success)
        case .errored:
            WKInterfaceDevice.current().play(.failure)
        case .running:
            break
        }
        #endif
    }

    #if os(watchOS)
    private func playWaiting() {
        let device = WKInterfaceDevice.current()
        device.play(.notification)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            device.play(.notification)
        }
    }
    #endif
}
