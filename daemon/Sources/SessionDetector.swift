import Foundation

struct DetectedProcess {
    let pid: Int
    let arguments: String
}

struct SessionDetector {
    private var knownSessions: [Int: ClaudeSession] = [:]
    /// Tracks how many consecutive polls a PID has been idle (CPU < threshold)
    private var idleCount: [Int: Int] = [:]
    /// Number of consecutive idle polls before reporting waitingForInput
    private let idleThreshold = 3

    private func runCommand(_ command: String, arguments: [String]) -> String? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: command)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }

    private func findClaudeProcesses() -> [DetectedProcess] {
        guard let output = runCommand("/usr/bin/pgrep", arguments: ["-x", "claude"]) else {
            return []
        }
        let myPID = ProcessInfo.processInfo.processIdentifier
        return output.components(separatedBy: "\n").compactMap { line in
            guard let pid = Int(line.trimmingCharacters(in: .whitespaces)),
                  pid != Int(myPID) else { return nil }
            return DetectedProcess(pid: pid, arguments: "")
        }
    }

    private func getWorkingDirectory(pid: Int) -> String? {
        guard let output = runCommand("/usr/sbin/lsof", arguments: ["-a", "-d", "cwd", "-Fn", "-p", "\(pid)"]) else {
            return nil
        }
        let lines = output.components(separatedBy: "\n")
        var foundPid = false
        for line in lines {
            if line == "p\(pid)" {
                foundPid = true
            } else if foundPid && line.hasPrefix("n/") {
                return String(line.dropFirst())
            } else if foundPid && line.hasPrefix("p") {
                break
            }
        }
        return nil
    }

    private func getCPUUsage(pid: Int) -> Double? {
        guard let output = runCommand("/bin/ps", arguments: ["-p", "\(pid)", "-o", "%cpu="]) else {
            return nil
        }
        return Double(output.trimmingCharacters(in: .whitespaces))
    }

    private func makeSessionID(pid: Int, cwd: String) -> String {
        let input = "\(pid)-\(cwd)"
        var hash: UInt64 = 5381
        for byte in input.utf8 {
            hash = ((hash << 5) &+ hash) &+ UInt64(byte)
        }
        return String(format: "%016llx", hash)
    }

    mutating func detect() -> [ClaudeSession] {
        let processes = findClaudeProcesses()
        let now = Date()
        var currentSessions: [Int: ClaudeSession] = [:]

        for proc in processes {
            guard let cwd = getWorkingDirectory(pid: proc.pid) else { continue }
            let cpu = getCPUUsage(pid: proc.pid) ?? 0
            let sessionID = makeSessionID(pid: proc.pid, cwd: cwd)

            // Debounce: only mark as waitingForInput after idleThreshold consecutive idle polls
            let state: SessionState
            if cpu > 5 {
                idleCount[proc.pid] = 0
                state = .running
            } else {
                let count = (idleCount[proc.pid] ?? 0) + 1
                idleCount[proc.pid] = count
                if count >= idleThreshold {
                    state = .waitingForInput
                } else {
                    // Still debouncing — keep previous state or default to running
                    state = knownSessions[proc.pid]?.state ?? .running
                }
            }

            if var existing = knownSessions[proc.pid] {
                existing.state = state
                existing.lastUpdatedAt = now
                currentSessions[proc.pid] = existing
            } else {
                let session = ClaudeSession(
                    id: sessionID,
                    pid: proc.pid,
                    workingDirectory: cwd,
                    state: state,
                    startedAt: now,
                    lastUpdatedAt: now,
                    ghosttyTab: nil
                )
                currentSessions[proc.pid] = session
            }
        }

        // Detect finished sessions (PIDs that disappeared)
        var result = Array(currentSessions.values)
        for (pid, session) in knownSessions where currentSessions[pid] == nil {
            var finished = session
            finished.state = .finished
            finished.lastUpdatedAt = now
            result.append(finished)
            idleCount.removeValue(forKey: pid)
        }

        knownSessions = currentSessions
        return result
    }
}
