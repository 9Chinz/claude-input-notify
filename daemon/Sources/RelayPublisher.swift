import Foundation

struct RelayPublisher {
    let topicURL: URL
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    init(topic: String) {
        self.topicURL = URL(string: "https://ntfy.sh/\(topic)")!
    }

    func publish(sessions: [ClaudeSession]) async throws {
        let machineName = Host.current().localizedName ?? ProcessInfo.processInfo.hostName
        let message = RelayMessage(
            sessions: sessions,
            timestamp: Date(),
            machineName: machineName
        )
        let jsonData = try encoder.encode(message)

        var request = URLRequest(url: topicURL)
        request.httpMethod = "POST"
        request.httpBody = jsonData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (_, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode >= 300 {
            print("Warning: ntfy returned status \(http.statusCode)")
        }
    }
}
