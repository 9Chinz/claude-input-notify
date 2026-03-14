# CC Watch — Apple Watch Claude Code Session Monitor

## Problem

When Claude Code finishes running or waits for input in Ghostty terminal, macOS notifications only work if you're looking at your screen. There's no way to know a session needs attention when you're away from your desk.

## Solution

An Apple Watch app that monitors Claude Code sessions running on your Mac and sends haptic alerts to your wrist when a session finishes or waits for input. Supports multiple simultaneous sessions and tells you exactly which project needs attention and where it lives in Ghostty.

---

## Architecture Overview

```
┌─────────────┐      ┌──────────────┐      ┌──────────────┐      ┌─────────────┐
│  Mac Daemon  │ ───► │  Relay Layer │ ───► │  iPhone App  │ ───► │ Apple Watch │
│  (detector)  │      │  (ntfy.sh /  │      │  (companion) │      │   (alerts)  │
│              │      │  WebSocket)  │      │              │      │             │
└─────────────┘      └──────────────┘      └──────────────┘      └─────────────┘
```

### Why this chain?

- Apple Watch can't do arbitrary background network requests reliably
- iPhone must act as the bridge via `WatchConnectivity` framework
- Mac daemon is the source of truth — it monitors the actual processes

---

## Layer 1: Mac Daemon (Session Detector)

### Responsibility

Monitor all running Claude Code processes on macOS and detect their state.

### Session Detection Approaches (pick one or combine)

| Approach | How it works | Pros | Cons |
|----------|-------------|------|------|
| **Process monitoring** | Poll `claude` child processes via `ps`/`lsof`. When CPU drops to near-zero and process is alive → likely waiting for input. | No terminal modification needed | Heuristic, may misdetect |
| **PTY output scraping** | Read terminal output, match Claude Code's input prompt pattern (the `❯` or `>` prompt). | Accurate state detection | Requires access to PTY or tmux pane |
| **tmux wrapping** | Run Claude Code inside `tmux`, sidecar reads pane content via `tmux capture-pane`. | Most reliable, works with any terminal | Requires tmux setup |
| **Wrapper script** | Wrap `claude` command; script notifies on exit. | Simplest for "finished" state | Doesn't catch "waiting for input" mid-session |

### Session Identity

Each session is identified by:

- **PID** of the Claude Code (Node.js) process
- **Working directory** (`lsof -p PID | grep cwd` or `/proc/PID/cwd`)
- **Display name** = last component of working directory (e.g., `~/dev/quiz-app` → `quiz-app`)
- **Ghostty window/tab** (if detectable via accessibility APIs or Ghostty's CLI)

### Session States

```
running          → Claude Code is actively processing (CPU > threshold)
waitingForInput  → Claude Code is idle, showing input prompt
finished         → Claude Code process exited
errored          → Claude Code process exited with non-zero code
```

### Output

The daemon publishes a `RelayMessage` containing all current sessions as JSON:

```json
{
  "sessions": [
    {
      "id": "abc123",
      "pid": 48291,
      "workingDirectory": "/Users/chin/dev/quiz-app",
      "state": "waitingForInput",
      "startedAt": "2026-03-14T10:30:00Z",
      "lastUpdatedAt": "2026-03-14T10:36:45Z",
      "ghosttyTab": { "windowIndex": 0, "tabIndex": 1 }
    }
  ],
  "timestamp": "2026-03-14T10:37:00Z",
  "machineName": "Chin-MBP"
}
```

### Tech

- Language: Swift (for native macOS APIs) or Node.js/shell script (faster to prototype)
- Runs as a LaunchAgent or background process
- Polls every 2-5 seconds

---

## Layer 2: Relay Layer

### Responsibility

Transport session state from Mac to iPhone. The Mac and iPhone may not always be on the same network.

### Options (ranked by recommendation)

#### Option A: ntfy.sh (recommended for MVP)

- Free, zero-infrastructure push relay
- Mac daemon POSTs JSON to `https://ntfy.sh/your-private-topic`
- iPhone subscribes to the same topic
- Works across networks, even cellular
- No server to maintain

```bash
# Mac daemon publishes:
curl -d '{"sessions": [...]}' https://ntfy.sh/ccwatch-chin-secret-topic

# iPhone subscribes via SSE or polling
```

#### Option B: Local WebSocket

- Mac runs a tiny WebSocket server (e.g., on port 8765)
- iPhone connects when on same WiFi
- Lower latency, fully offline/private
- Doesn't work when away from home network

#### Option C: CloudKit

- Mac writes to iCloud shared container
- iPhone/Watch observe changes via CloudKit subscriptions
- Works anywhere, Apple-native, no third-party dependency
- Slightly higher latency (seconds), more code to write

---

## Layer 3: iPhone Companion App

### Responsibility

- Receive session updates from the relay
- Forward to Apple Watch via `WatchConnectivity`
- Show a dashboard mirror of sessions (optional but nice)
- Handle notification permissions
- Settings: relay URL, alert preferences, which states to notify on

### Key Framework

`WatchConnectivity` — two methods:

- `sendMessage(_:)` — real-time, Watch app must be in foreground
- `transferUserInfo(_:)` — background-safe, queued delivery, works even when Watch app isn't open

### Background Refresh

Use `BGAppRefreshTask` to periodically check relay even when app is backgrounded.

---

## Layer 4: Apple Watch App

### Screens

#### 1. Session List (main view)

- Shows all active Claude Code sessions
- Sorted by urgency: waiting > errored > running > finished
- Each row: status dot (color-coded) + project name + status subtitle
- Actionable sessions (waiting/errored) get a subtle highlight border
- Empty state when no sessions running

#### 2. Session Detail (tap a row)

- Status with color
- Full working directory path (monospaced)
- Total session duration
- Ghostty tab/window location
- (Future: last Claude Code output snippet)

#### 3. Notification (wrist tap)

- Fires on state transitions (running → waiting, running → finished, etc.)
- Shows project name + new status + directory
- Action buttons: Dismiss / Open Mac (future: could trigger macOS focus via relay)

### Haptic Patterns

| State | Haptic | Rationale |
|-------|--------|-----------|
| Waiting for input | Double `.notification` tap | Unmistakable, needs action |
| Finished | Single `.success` | Gentle confirmation |
| Errored | Single `.failure` | Urgent but different from waiting |
| Running | None | No alert needed |

### Watch Face Complication

- **Circular**: session count number + colored status dots
- **Rectangular**: most urgent session name + summary ("2 running · 1 waiting")
- Refreshes every 30s when active, every 5m when idle
- Data shared via App Group `UserDefaults`

### Color Scheme

| State | Dot Color | Card Background |
|-------|-----------|-----------------|
| Running | Green `#34C759` | Dark green tint |
| Waiting for input | Yellow `#FFD60A` | Dark yellow tint |
| Finished | Purple `#5E5CE6` | Dark purple tint |
| Errored | Red `#FF3B30` | Dark red tint |

---

## Data Model

```swift
struct ClaudeSession: Identifiable, Codable {
    let id: String              // Hash of pid + cwd
    let pid: Int
    let workingDirectory: String
    var state: SessionState     // .running | .waitingForInput | .finished | .errored
    var startedAt: Date
    var lastUpdatedAt: Date
    var ghosttyTab: GhosttyLocation?
    
    var displayName: String     // Derived: last path component
}

struct GhosttyLocation: Codable {
    let windowIndex: Int
    let tabIndex: Int
}

struct RelayMessage: Codable {
    let sessions: [ClaudeSession]
    let timestamp: Date
    let machineName: String
}
```

---

## Development Plan

### Phase 1: Mac Daemon Prototype (start here)

- [ ] Shell script or Node.js that detects Claude Code processes
- [ ] Determine session state (running vs idle)
- [ ] Publish JSON to ntfy.sh topic
- [ ] Test with multiple concurrent Claude Code sessions

### Phase 2: iPhone Companion

- [ ] Create iOS app target
- [ ] Subscribe to ntfy.sh topic
- [ ] Parse session updates
- [ ] Forward to Watch via WatchConnectivity
- [ ] Request notification permissions

### Phase 3: Watch App

- [ ] Create watchOS target in same Xcode project
- [ ] Build SessionListView, SessionDetailView
- [ ] Implement SessionViewModel with WCSessionDelegate
- [ ] Add haptic patterns
- [ ] Test notification delivery on real device

### Phase 4: Watch Complication

- [ ] Implement TimelineProvider
- [ ] Build circular + rectangular complication views
- [ ] Share data via App Group UserDefaults

### Phase 5: Polish

- [ ] Settings screen (relay URL, notification preferences)
- [ ] Session history / log
- [ ] "Open Mac" action via relay (focus Ghostty window)
- [ ] Multi-Mac support (machineName field)
- [ ] Auto-cleanup of stale sessions

---

## Tech Stack Summary

| Component | Language | Key Frameworks/Tools |
|-----------|----------|---------------------|
| Mac daemon | Swift or Node.js | Foundation, Process APIs |
| Relay | ntfy.sh (hosted) | HTTP POST + SSE |
| iPhone app | Swift | SwiftUI, WatchConnectivity, BGTaskScheduler |
| Watch app | Swift | SwiftUI, WatchKit, WidgetKit, UserNotifications |

## Xcode Project Structure

```
CCWatch/
├── Shared/Models/ClaudeSession.swift
├── WatchApp/
│   ├── Views/ (SessionListView, SessionDetailView, SessionRowView, StatusDot)
│   ├── SessionViewModel.swift
│   ├── HapticManager.swift
│   └── Complications/ComplicationViews.swift
├── iPhoneApp/
│   ├── Views/ (DashboardView, SettingsView)
│   └── BackgroundTasks/RelayPoller.swift
└── MacDaemon/ (separate project or script)
    ├── SessionDetector
    └── RelayPublisher
```

---

## Open Questions

1. **Ghostty tab detection** — Does Ghostty expose window/tab info via CLI or accessibility APIs? Need to investigate.
2. **PTY prompt pattern** — What exact pattern does Claude Code show when waiting for input? Need to capture this.
3. **Background limits** — iOS background refresh is throttled by the system. How reliable is near-real-time delivery? ntfy.sh push notifications might be more reliable than polling.
4. **Multi-Mac** — If running Claude Code on multiple machines, the relay needs to namespace by machine. The `machineName` field handles this but UI needs grouping.
