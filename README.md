# CC Watch

Real-time Apple Watch notifications for your Claude Code sessions. Know instantly when Claude finishes a task or needs your input — even when you're away from your desk.

<p align="center">
  <img src="assets/demo-iphone.png" alt="iPhone Dashboard" width="280" />
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="assets/demo-watch.png" alt="Apple Watch Notifications" width="220" />
</p>

## What is this?

CC Watch monitors Claude Code sessions running on your Mac and sends haptic alerts straight to your Apple Watch. It tracks multiple concurrent sessions, shows which project needs attention, and taps your wrist with distinct haptic patterns depending on whether Claude is waiting for input, finished, or errored.

No more staring at your terminal waiting for Claude to finish. Walk away, grab coffee, and your watch will let you know when it's time to come back.

## How it works

CC Watch is a 4-layer distributed system:

```
┌─────────────┐      ┌──────────────┐      ┌──────────────┐      ┌─────────────┐
│  Mac Daemon  │ ───► │   ntfy.sh    │ ───► │  iPhone App  │ ───► │ Apple Watch │
│  (detector)  │      │   (relay)    │      │  (companion) │      │   (alerts)  │
└─────────────┘      └──────────────┘      └──────────────┘      └─────────────┘
```

1. **Mac Daemon** — Polls for `claude` processes every 1s using `pgrep`/`lsof`/`ps`. Determines session state based on CPU usage and publishes JSON updates.
2. **ntfy.sh Relay** — Free push relay service. The daemon POSTs to a configured topic, the iPhone subscribes via SSE streaming. No server infrastructure needed.
3. **iPhone App** — Receives session updates from ntfy.sh, tracks state transitions, sends local notifications, and bridges data to the Watch via `WatchConnectivity`.
4. **Apple Watch App** — Displays active sessions sorted by urgency, plays distinct haptic patterns per state, and caches sessions in UserDefaults for offline access.

## Requirements

- **macOS** with Claude Code installed
- **Xcode 16+** (Swift 6, SwiftUI)
- **iPhone** running iOS 18+
- **Apple Watch** running watchOS 11+
- **Swift 6.0+** toolchain (for the daemon)
- A free [ntfy.sh](https://ntfy.sh) topic name (any unique string — must match between daemon and iPhone app)

## Setup & Development

### 1. Clone the repository

```bash
git clone https://github.com/user/claude-code-notify.git
cd claude-code-notify
```

### 2. Build & run the Mac Daemon

The daemon is a standalone Swift package that monitors Claude Code processes and publishes state to ntfy.sh.

```bash
cd daemon
swift build                                    # debug build
swift build -c release                         # release build
swift run cc-watch-daemon --topic <your-topic>  # run with a topic name
```

Or set the topic via environment variable:

```bash
CCWATCH_TOPIC=my-secret-topic swift run cc-watch-daemon
```

### 3. Build & run the iOS + watchOS Apps

Open the Xcode project and build either via Xcode UI or command line:

```bash
# iOS app
xcodebuild -scheme "claude-code-notify" \
  -destination 'platform=iOS Simulator,name=iPhone 16' build

# watchOS app
xcodebuild -scheme "claude-code-notify Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 10 (46mm)' build
```

### 4. Configure the ntfy.sh topic

In the iPhone app's **Settings** tab, enter the same topic name you used for the daemon. Both sides must use the same topic to communicate.

### 5. Run tests

```bash
xcodebuild test -scheme "claude-code-notify" \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Design System

### Session States

Each Claude Code session can be in one of four states, each with a distinct color and haptic:

| State | Color | Dot | Haptic | Meaning |
|-------|-------|-----|--------|---------|
| **Running** | Green `#34C759` | 🟢 | None | Claude is actively processing |
| **Waiting for Input** | Yellow `#FFD60A` | 🟡 | Double tap | Claude needs your input |
| **Finished** | Purple `#5E5CE6` | 🟣 | Success | Session completed successfully |
| **Errored** | Red `#FF3B30` | 🔴 | Failure | Session exited with an error |

### Session Sorting

Sessions are sorted by urgency: **Waiting for Input > Errored > Running > Finished**. The most actionable sessions always appear at the top.

### Session Identity

Each session is identified by a DJB2 hash of `pid-workingDirectory`. The display name shown in the UI is the last path component of the working directory (e.g., `/Users/chin/dev/quiz-app` → `quiz-app`).

## Project Structure

```
claude-code-notify/
├── daemon/                              # Layer 1: Mac Daemon (Swift Package)
│   ├── Package.swift
│   └── Sources/
│       ├── main.swift                   # Entry point, argument parsing
│       ├── SessionDetector.swift        # Process monitoring via pgrep/lsof/ps
│       ├── RelayPublisher.swift         # HTTP POST to ntfy.sh
│       └── Models/
│           └── ClaudeSession.swift      # Session model for daemon
│
├── claude-code-notify/                  # Layer 3: iPhone Companion App
│   ├── claude_code_notifyApp.swift      # App entry point
│   ├── Models/
│   │   ├── ClaudeSession.swift          # Session model (iOS)
│   │   ├── SessionColors.swift          # Color definitions per state
│   │   └── WatchConnectivityConstants.swift
│   ├── Services/
│   │   ├── NtfyService.swift            # SSE streaming from ntfy.sh
│   │   ├── SessionStore.swift           # Session state management
│   │   ├── NotificationService.swift    # Local push notifications
│   │   └── PhoneConnectivityService.swift  # WatchConnectivity bridge
│   └── Views/
│       ├── DashboardView.swift          # Main session list
│       ├── SessionRowView.swift         # Individual session row
│       └── SettingsView.swift           # Topic & notification config
│
├── claude-code-notify Watch App/        # Layer 4: Apple Watch App
│   ├── claude_code_notifyApp.swift      # App entry point
│   ├── Models/
│   │   ├── ClaudeSession.swift          # Session model (watchOS)
│   │   ├── SessionColors.swift          # Color definitions per state
│   │   └── WatchConnectivityConstants.swift
│   ├── Services/
│   │   ├── WatchConnectivityService.swift  # Receives data from iPhone
│   │   ├── WatchSessionStore.swift      # Session state + transitions
│   │   ├── HapticManager.swift          # Haptic patterns per state
│   │   └── NotificationDelegate.swift   # Watch notification handling
│   └── Views/
│       ├── SessionListView.swift        # Main session list
│       ├── SessionDetailView.swift      # Tap into a session
│       ├── SessionRowView.swift         # Individual session row
│       └── StatusDotView.swift          # Color-coded status indicator
│
├── assets/                              # Screenshots and demo images
├── CC-WATCH-SPEC.md                     # Full architecture spec
└── CLAUDE.md                            # Claude Code project instructions
```

## Development Guidelines

- **No external dependencies** — the entire project uses only Apple frameworks (SwiftUI, WatchConnectivity, UserNotifications, WatchKit, Foundation).
- **Models are duplicated** across the iOS app, Watch app, and daemon targets. They are not shared via a framework — if you change the data model, update it in all three places.
- **State management** uses `@Observable` classes with `@AppStorage`/`UserDefaults` for persistence.
- **ntfy.sh relay** requires no infrastructure. The daemon POSTs to `https://ntfy.sh/{topic}` and the iPhone subscribes via SSE at `https://ntfy.sh/{topic}/json`. The topic must match on both sides.
- **WatchConnectivity** uses `sendMessage` for real-time delivery (Watch app in foreground) and `transferUserInfo` for background-safe queued delivery.

## License

MIT
