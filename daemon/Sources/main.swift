import Foundation

func printUsage() {
    print("Usage: cc-watch-daemon --topic <ntfy-topic>")
    print("  or set CCWATCH_TOPIC environment variable")
}

// Parse topic from args or env
var topic: String?
let args = CommandLine.arguments
if let idx = args.firstIndex(of: "--topic"), idx + 1 < args.count {
    topic = args[idx + 1]
} else {
    topic = ProcessInfo.processInfo.environment["CCWATCH_TOPIC"]
}

guard let topic, !topic.isEmpty else {
    printUsage()
    exit(1)
}

print("CC Watch Daemon starting...")
print("Topic: \(topic)")
print("Polling every 1 second. Press Ctrl+C to stop.")

let publisher = RelayPublisher(topic: topic)
var detector = SessionDetector()
var previousHash: Int = 0

// Main loop
while true {
    let sessions = detector.detect()

    // Only publish if state changed
    let currentHash = sessions.map { "\($0.id):\($0.state.rawValue)" }.sorted().hashValue
    if currentHash != previousHash {
        previousHash = currentHash

        if sessions.isEmpty {
            print("[\(ISO8601DateFormatter().string(from: Date()))] No Claude Code sessions detected")
        } else {
            print("[\(ISO8601DateFormatter().string(from: Date()))] \(sessions.count) session(s):")
            for s in sessions {
                print("  \(s.displayName) (PID \(s.pid)) — \(s.state.rawValue)")
            }
        }

        Task {
            do {
                try await publisher.publish(sessions: sessions)
            } catch {
                print("Error publishing: \(error.localizedDescription)")
            }
        }
    }

    Thread.sleep(forTimeInterval: 1)
}
