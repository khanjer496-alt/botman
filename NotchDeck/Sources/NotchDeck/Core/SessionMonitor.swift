import Foundation
import AppKit
import Combine

/// Polls known agent transcript locations and publishes live sessions.
/// Currently supports Claude Code (~/.claude/projects/**/*.jsonl); the scan
/// is provider-shaped so more agents can be added later.
final class SessionMonitor: ObservableObject {
    @Published private(set) var sessions: [AgentSession] = []

    /// Sessions with no writes for this long are considered gone.
    private let staleAfter: TimeInterval = 15 * 60
    /// File written within this window means the agent is actively working.
    private let workingWindow: TimeInterval = 8

    private var timer: Timer?
    private var previousStates: [String: SessionState] = [:]
    private let scanQueue = DispatchQueue(label: "notchdeck.scan")

    func start() {
        scanQueue.async { self.scan() }
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.scanQueue.async { self?.scan() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func scan() {
        let found = scanClaudeCode()
        // Alert when a session newly needs the user's attention.
        for session in found {
            let previous = previousStates[session.id]
            if (session.state == .waiting || session.state == .yourTurn),
               previous == .working {
                NSSound(named: "Glass")?.play()
            }
            previousStates[session.id] = session.state
        }
        let sorted = found.sorted { a, b in
            if a.state == b.state { return a.lastActivity > b.lastActivity }
            return rank(a.state) < rank(b.state)
        }
        DispatchQueue.main.async { self.sessions = sorted }
    }

    private func rank(_ s: SessionState) -> Int {
        switch s {
        case .waiting: return 0
        case .yourTurn: return 1
        case .working: return 2
        case .idle: return 3
        }
    }

    private func scanClaudeCode() -> [AgentSession] {
        let fm = FileManager.default
        let root = NSHomeDirectory() + "/.claude/projects"
        guard let projectDirs = try? fm.contentsOfDirectory(atPath: root) else { return [] }

        var out: [AgentSession] = []
        let now = Date()

        for dir in projectDirs {
            let dirPath = root + "/" + dir
            guard let files = try? fm.contentsOfDirectory(atPath: dirPath) else { continue }
            for file in files where file.hasSuffix(".jsonl") {
                let path = dirPath + "/" + file
                guard let attrs = try? fm.attributesOfItem(atPath: path),
                      let mtime = attrs[.modificationDate] as? Date else { continue }
                let age = now.timeIntervalSince(mtime)
                if age > staleAfter { continue }

                let parsed = ClaudeTranscriptParser.parseTail(of: path)

                let state: SessionState
                if age < workingWindow {
                    state = .working
                } else if parsed.hasPendingToolUse {
                    state = .waiting
                } else if parsed.lastEntryIsAssistantText {
                    state = .yourTurn
                } else {
                    state = .idle
                }

                out.append(AgentSession(
                    id: (file as NSString).deletingPathExtension,
                    transcriptPath: path,
                    projectDir: parsed.cwd ?? projectPathFromEncodedDir(dir),
                    agentName: "Claude Code",
                    state: state,
                    model: parsed.model,
                    contextTokens: parsed.contextTokens,
                    lastActivity: mtime
                ))
            }
        }
        return out
    }

    /// Claude Code encodes project paths as directory names with '/' -> '-'.
    /// Best-effort decode for display when the transcript had no cwd field.
    private func projectPathFromEncodedDir(_ dir: String) -> String {
        dir.replacingOccurrences(of: "-", with: "/")
    }
}
