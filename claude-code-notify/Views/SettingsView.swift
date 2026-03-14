import SwiftUI

struct SettingsView: View {
    @AppStorage("ntfyTopic") private var ntfyTopic = ""
    @AppStorage("alertOnWaiting") private var alertOnWaiting = true
    @AppStorage("alertOnFinished") private var alertOnFinished = true
    @AppStorage("alertOnErrored") private var alertOnErrored = true

    var onTopicChanged: ((String) -> Void)?

    var body: some View {
        NavigationStack {
            Form {
                Section("Relay") {
                    TextField("ntfy.sh topic", text: $ntfyTopic)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit {
                            onTopicChanged?(ntfyTopic)
                        }
                }

                Section("Watch Alerts") {
                    Toggle("Waiting for Input", isOn: $alertOnWaiting)
                    Toggle("Finished", isOn: $alertOnFinished)
                    Toggle("Errored", isOn: $alertOnErrored)
                }

                Section {
                    Text("Run the daemon on your Mac:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("swift run cc-watch-daemon --topic \(ntfyTopic.isEmpty ? "<topic>" : ntfyTopic)")
                        .font(.caption)
                        .monospaced()
                        #if !os(watchOS)
                    .textSelection(.enabled)
                    #endif
                }
            }
            .navigationTitle("Settings")
        }
    }
}
