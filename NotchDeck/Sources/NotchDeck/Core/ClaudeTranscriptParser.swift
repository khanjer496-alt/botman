import Foundation

/// Parses the tail of a Claude Code session transcript (JSONL) to infer
/// what the agent is doing right now.
enum ClaudeTranscriptParser {

    struct Result {
        var cwd: String?
        var model: String?
        var contextTokens: Int?
        var hasPendingToolUse: Bool
        var lastEntryIsAssistantText: Bool
    }

    /// Read the last `maxBytes` of the file and parse entries from the end.
    static func parseTail(of path: String, maxBytes: Int = 256 * 1024) -> Result {
        var result = Result(cwd: nil, model: nil, contextTokens: nil,
                            hasPendingToolUse: false, lastEntryIsAssistantText: false)

        guard let handle = FileHandle(forReadingAtPath: path) else { return result }
        defer { try? handle.close() }

        let size = (try? handle.seekToEnd()) ?? 0
        let start = size > UInt64(maxBytes) ? size - UInt64(maxBytes) : 0
        try? handle.seek(toOffset: start)
        guard let data = try? handle.readToEnd(),
              let text = String(data: data, encoding: .utf8) else { return result }

        let lines = text.split(separator: "\n").map(String.init)

        var pendingToolUseIDs = Set<String>()
        var lastMeaningfulType: String?
        var lastAssistantHadText = false

        for line in lines {
            guard let data = line.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else { continue }

            if let cwd = obj["cwd"] as? String { result.cwd = cwd }

            let type = obj["type"] as? String
            let message = obj["message"] as? [String: Any]

            if type == "assistant", let message {
                if let model = message["model"] as? String { result.model = model }
                if let usage = message["usage"] as? [String: Any] {
                    let input = (usage["input_tokens"] as? Int) ?? 0
                    let cacheRead = (usage["cache_read_input_tokens"] as? Int) ?? 0
                    let cacheWrite = (usage["cache_creation_input_tokens"] as? Int) ?? 0
                    result.contextTokens = input + cacheRead + cacheWrite
                }
                lastAssistantHadText = false
                if let content = message["content"] as? [[String: Any]] {
                    for block in content {
                        switch block["type"] as? String {
                        case "tool_use":
                            if let id = block["id"] as? String { pendingToolUseIDs.insert(id) }
                        case "text":
                            lastAssistantHadText = true
                        default:
                            break
                        }
                    }
                }
                lastMeaningfulType = "assistant"
            } else if type == "user", let message {
                if let content = message["content"] as? [[String: Any]] {
                    for block in content where block["type"] as? String == "tool_result" {
                        if let id = block["tool_use_id"] as? String {
                            pendingToolUseIDs.remove(id)
                        }
                    }
                }
                lastMeaningfulType = "user"
            }
        }

        result.hasPendingToolUse = !pendingToolUseIDs.isEmpty
        result.lastEntryIsAssistantText = (lastMeaningfulType == "assistant") && lastAssistantHadText
        return result
    }
}
