# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CC Watch is a distributed system that monitors Claude Code sessions on macOS and sends real-time alerts to an Apple Watch via an iPhone companion app. It uses a 4-layer architecture: **Mac daemon → ntfy.sh relay → iPhone → Apple Watch**.

## Build Commands

### Mac Daemon (Swift Package Manager)
```bash
cd daemon && swift build              # debug build
cd daemon && swift build -c release   # release build
cd daemon && swift run cc-watch-daemon --topic <ntfy-topic>
# Or: CCWATCH_TOPIC=<topic> swift run cc-watch-daemon
```

### iOS + watchOS Apps (Xcode)
```bash
xcodebuild -scheme "claude-code-notify" -destination 'platform=iOS Simulator,name=iPhone 16' build
xcodebuild -scheme "claude-code-notify Watch App" -destination 'platform=watchOS Simulator,name=Apple Watch Series 10 (46mm)' build
```

### Tests
```bash
xcodebuild test -scheme "claude-code-notify" -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Architecture

### Layer 1: Mac Daemon (`daemon/Sources/`)
Polls for `claude` processes every 1s using `pgrep`/`lsof`/`ps`. Determines session state based on CPU usage (>5% = running, ≤5% for 3+ polls = waitingForInput). Publishes JSON to ntfy.sh via HTTP POST.

### Layer 2: ntfy.sh Relay
Free push relay — no infrastructure needed. Daemon POSTs to `https://ntfy.sh/{topic}`, iPhone subscribes via SSE streaming at `https://ntfy.sh/{topic}/json`. Topic name is user-configured (must match on daemon and iPhone).

### Layer 3: iPhone App (`claude-code-notify/`)
`NtfyService` streams from ntfy.sh with exponential backoff reconnection. `SessionStore` tracks state transitions and sends local notifications. `PhoneConnectivityService` bridges to Watch via WatchConnectivity (`sendMessage` for real-time, `transferUserInfo` for background).

### Layer 4: Watch App (`claude-code-notify Watch App/`)
`WatchSessionStore` receives sessions from iPhone, detects state transitions. `HapticManager` plays distinct haptic patterns per state (double tap for waitingForInput, success for finished, failure for errored). Sessions cached in UserDefaults for offline access.

## Key Patterns

- **No external dependencies** — all Apple frameworks (SwiftUI, WatchConnectivity, UserNotifications, WatchKit, Foundation)
- **Models are duplicated** across iOS app, Watch app, and daemon (not shared via a framework)
- **State management** uses `@Observable` classes and `@AppStorage`/`UserDefaults` for persistence
- **Session identity**: DJB2 hash of `pid-workingDirectory`; `displayName` is last path component of cwd
- **Session sorting**: by urgency order (waitingForInput > errored > running > finished)
- **Color scheme**: green (#34C759) running, yellow (#FFD60A) waiting, purple (#5E5CE6) finished, red (#FF3B30) errored

## Design Spec

`CC-WATCH-SPEC.md` contains the full architecture specification and design decisions.
