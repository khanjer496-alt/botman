import Foundation

/// Codex CLI (OpenAI / ChatGPT subscription).
/// Rollout transcripts live at ~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl.
/// Each line is {"timestamp": ..., "type": ..., "payload": {...}}.
struct CodexProvider: AgentProvider {
    let name = "Codex"

    func scan() -> [AgentSession] {
        let fm = FileManager.default
        var out: [AgentSession] = []
        let now = Date()

        // Live sessions are at most `staleAfter` old, so only today's and
        // yesterday's date directories can contain them.
        for dayPath in recentDayDirs() {
            guard let files = try? fm.contentsOfDirectory(atPath: dayPath) else { continue }
            for file in files where file.hasSuffix(".jsonl") {
                let path = dayPath + "/" + file
                guard let attrs = try? fm.attributesOfItem(atPath: path),
                      let mtime = attrs[.modificationDate] as? Date else { continue }
                let age = now.timeIntervalSince(mtime)
                if age > ScanTuning.staleAfter { continue }

                let parsed = parseTail(of: path)

                let state: SessionState
                if age < ScanTuning.workingWindow {
                    state = .working
                } else if parsed.approvalRequested || parsed.hasPendingCall {
                    state = .waiting
                } else if parsed.turnEnded {
                    state = .yourTurn
                } else {
                    state = .idle
                }

                out.append(AgentSession(
                    id: (file as NSString).deletingPathExtension,
                    transcriptPath: path,
                    projectDir: parsed.cwd ?? "?",
                    agentName: name,
                    processHint: "codex",
                    state: state,
                    model: parsed.model,
                    contextTokens: parsed.totalTokens,
                    lastActivity: mtime
                ))
            }
        }
        return out
    }

    private func recentDayDirs() -> [String] {
        let root = NSHomeDirectory() + "/.codex/sessions"
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy/MM/dd"
        fmt.timeZone = .current
        let today = fmt.string(from: Date())
        let yesterday = fmt.string(from: Date(timeIntervalSinceNow: -86400))
        return [root + "/" + yesterday, root + "/" + today]
    }

    // MARK: - Tail parsing

    private struct ParseResult {
        var cwd: String?
        var model: String?
        var totalTokens: Int?
        var hasPendingCall = false
        var approvalRequested = false
        var turnEnded = false
    }

    private func parseTail(of path: String, maxBytes: Int = 256 * 1024) -> ParseResult {
        var result = ParseResult()
        guard let handle = FileHandle(forReadingAtPath: path) else { return result }
        defer { try? handle.close() }

        let size = (try? handle.seekToEnd()) ?? 0
        let start = size > UInt64(maxBytes) ? size - UInt64(maxBytes) : 0
        try? handle.seek(toOffset: start)
        guard let data = try? handle.readToEnd(),
              let text = String(data: data, encoding: .utf8) else { return result }

        var pendingCallIDs = Set<String>()

        for line in text.split(separator: "\n") {
            guard let lineData = line.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                  let type = obj["type"] as? String,
                  let payload = obj["payload"] as? [String: Any]
            else { continue }

            switch type {
            case "session_meta", "turn_context":
                if let cwd = payload["cwd"] as? String { result.cwd = cwd }
                if let model = payload["model"] as? String { result.model = model }

            case "response_item":
                switch payload["type"] as? String {
                case "function_call", "local_shell_call", "custom_tool_call":
                    if let id = payload["call_id"] as? String { pendingCallIDs.insert(id) }
                    result.turnEnded = false
                case "function_call_output", "custom_tool_call_output":
                    if let id = payload["call_id"] as? String { pendingCallIDs.remove(id) }
                    result.turnEnded = false
                case "message":
                    // An assistant message is how a turn ends in the rollout.
                    result.turnEnded = (payload["role"] as? String) == "assistant"
                default:
                    break
                }

            case "event_msg":
                switch payload["type"] as? String {
                case "exec_approval_request", "apply_patch_approval_request",
                     "elicitation_request":
                    result.approvalRequested = true
                case "task_started", "user_message":
                    result.approvalRequested = false
                    result.turnEnded = false
                case "task_complete", "turn_complete":
                    result.approvalRequested = false
                    result.turnEnded = true
                case "token_count":
                    if let info = payload["info"] as? [String: Any],
                       let usage = info["total_token_usage"] as? [String: Any],
                       let total = usage["total_tokens"] as? Int {
                        result.totalTokens = total
                    }
                default:
                    break
                }

            default:
                break
            }
        }

        result.hasPendingCall = !pendingCallIDs.isEmpty
        return result
    }
}
