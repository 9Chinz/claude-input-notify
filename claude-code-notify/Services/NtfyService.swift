import Foundation

@Observable
final class NtfyService {
    var sessions: [ClaudeSession] = []
    var isConnected = false

    private var topic: String
    private var streamTask: Task<Void, Never>?
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    init(topic: String) {
        self.topic = topic
    }

    func updateTopic(_ newTopic: String) {
        topic = newTopic
        disconnect()
        connect()
    }

    func connect() {
        guard streamTask == nil else { return }
        streamTask = Task { [weak self] in
            guard let self else { return }
            var backoff: TimeInterval = 1
            while !Task.isCancelled {
                do {
                    try await self.stream()
                } catch is CancellationError {
                    break
                } catch {
                    await MainActor.run { self.isConnected = false }
                    try? await Task.sleep(for: .seconds(backoff))
                    backoff = min(backoff * 2, 30)
                }
            }
        }
    }

    func disconnect() {
        streamTask?.cancel()
        streamTask = nil
        isConnected = false
    }

    private func stream() async throws {
        let url = URL(string: "https://ntfy.sh/\(topic)/json")!

        let (bytes, response) = try await URLSession.shared.bytes(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }

        await MainActor.run { self.isConnected = true }

        for try await line in bytes.lines {
            guard !line.isEmpty else { continue }
            try await processLine(line)
        }

        // Stream ended normally — will reconnect via the loop
        await MainActor.run { self.isConnected = false }
    }

    private func processLine(_ line: String) async throws {
        guard let data = line.data(using: .utf8) else { return }

        // ntfy wraps messages in an envelope with an "event" and "message" field
        struct NtfyEnvelope: Codable {
            let event: String?
            let message: String?
        }

        guard let envelope = try? decoder.decode(NtfyEnvelope.self, from: data) else { return }

        // Only process "message" events (skip "open", "keepalive", etc.)
        guard envelope.event == "message", let messageStr = envelope.message else { return }
        guard let messageData = messageStr.data(using: .utf8) else { return }

        guard let relayMessage = try? decoder.decode(RelayMessage.self, from: messageData) else { return }

        await MainActor.run {
            self.sessions = relayMessage.sessions
        }
    }
}
