//
//  claude_code_notifyApp.swift
//  claude-code-notify
//
//  Created by Chinnapat Limprathan on 15/3/2569 BE.
//

import SwiftUI

@main
struct claude_code_notifyApp: App {
    @State private var ntfyService: NtfyService
    @State private var sessionStore: SessionStore

    init() {
        let topic = UserDefaults.standard.string(forKey: "ntfyTopic") ?? ""
        let ntfy = NtfyService(topic: topic)
        let connectivity = PhoneConnectivityService()
        let store = SessionStore(connectivityService: connectivity)
        _ntfyService = State(initialValue: ntfy)
        _sessionStore = State(initialValue: store)
    }

    var body: some Scene {
        WindowGroup {
            TabView {
                Tab("Dashboard", systemImage: "terminal") {
                    DashboardView(
                        sessions: sessionStore.sessions,
                        isConnected: ntfyService.isConnected
                    )
                }
                Tab("Settings", systemImage: "gear") {
                    SettingsView { newTopic in
                        ntfyService.updateTopic(newTopic)
                    }
                }
            }
            .onAppear {
                NotificationService.requestPermission()
                let topic = UserDefaults.standard.string(forKey: "ntfyTopic") ?? ""
                if !topic.isEmpty {
                    ntfyService.connect()
                }
            }
            .onChange(of: ntfyService.sessions) {
                sessionStore.update(from: ntfyService.sessions)
            }
        }
    }
}
