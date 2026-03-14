import SwiftUI

extension SessionState {
    var color: Color {
        switch self {
        case .running: return Color(red: 0x34/255, green: 0xC7/255, blue: 0x59/255)
        case .waitingForInput: return Color(red: 0xFF/255, green: 0xD6/255, blue: 0x0A/255)
        case .finished: return Color(red: 0x5E/255, green: 0x5C/255, blue: 0xE6/255)
        case .errored: return Color(red: 0xFF/255, green: 0x3B/255, blue: 0x30/255)
        }
    }

    var tintColor: Color {
        color.opacity(0.15)
    }

    var label: String {
        switch self {
        case .running: return "Running"
        case .waitingForInput: return "Waiting for Input"
        case .finished: return "Finished"
        case .errored: return "Errored"
        }
    }
}
