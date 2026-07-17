import Foundation

/// Claude Code (Anthropic subscription CLI).
/// Sessions live at ~/.claude/projects/<encoded-cwd>/<session-id>.jsonl.
struct ClaudeCodeProvider: AgentProvider {
    let name = "Claude Code"

    func scan() -> [AgentSession] {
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
                if age > ScanTuning.staleAfter { continue }

                let parsed = ClaudeTranscriptParser.parseTail(of: path)

                let state: SessionState
                if age < ScanTuning.workingWindow {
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
                    projectDir: parsed.cwd ?? decodeProjectDir(dir),
                    agentName: name,
                    processHint: "claude",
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
    private func decodeProjectDir(_ dir: String) -> String {
        dir.replacingOccurrences(of: "-", with: "/")
    }
}
