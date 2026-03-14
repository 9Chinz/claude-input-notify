//
//  claude_code_notifyApp.swift
//  claude-code-notify Watch App
//
//  Created by Chinnapat Limprathan on 15/3/2569 BE.
//

import SwiftUI
import UserNotifications

@main
struct claude_code_notify_Watch_AppApp: App {
    @State private var sessionStore: WatchSessionStore
    private let connectivityService: WatchConnectivityService
    private let notificationDelegate: NotificationDelegate

    init() {
        let store = WatchSessionStore()
        _sessionStore = State(initialValue: store)

        let delegate = NotificationDelegate()
        self.notificationDelegate = delegate
        UNUserNotificationCenter.current().delegate = delegate

        let connectivity = WatchConnectivityService()
        self.connectivityService = connectivity

        connectivity.onSessionsReceived = { sessions in
            Task { @MainActor in
                store.update(sessions)
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            SessionListView(sessions: sessionStore.sessions)
        }
    }
}
