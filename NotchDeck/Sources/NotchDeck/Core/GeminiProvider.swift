import Foundation
import CryptoKit

/// Gemini CLI (Google account / subscription).
/// Gemini CLI keeps no continuous transcript, so detection is process-based:
/// find running `gemini` processes on a TTY, then read activity from the
/// per-project temp dir (~/.gemini/tmp/<sha256(cwd)>/), which the CLI touches
/// as it works. Approval prompts can't be distinguished, so states are
/// limited to working / your-turn.
struct GeminiProvider: AgentProvider {
    let name = "Gemini CLI"

    func scan() -> [AgentSession] {
        guard let psOut = Shell.run("/bin/ps", ["-axo", "pid=,tty=,command="]) else { return [] }

        var seen = Set<String>()
        var out: [AgentSession] = []
        let now = Date()

        for line in psOut.split(separator: "\n") {
            let parts = line.trimmingCharacters(in: .whitespaces)
                .split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
            guard parts.count == 3,
                  let pid = Int(parts[0]) else { continue }
            let tty = String(parts[1])
            let command = String(parts[2])

            guard tty.hasPrefix("ttys"),
                  isGeminiCommand(command),
                  let cwd = ProcessLocator.cwd(ofPid: pid) else { continue }

            let hash = sha256Hex(cwd)
            guard seen.insert(hash).inserted else { continue }

            let lastActivity = newestWrite(in: NSHomeDirectory() + "/.gemini/tmp/" + hash)
            let age = lastActivity.map { now.timeIntervalSince($0) }

            let state: SessionState
            if let age, age < ScanTuning.workingWindow {
                state = .working
            } else {
                state = .yourTurn
            }

            out.append(AgentSession(
                id: "gemini-" + String(hash.prefix(12)),
                transcriptPath: "",
                projectDir: cwd,
                agentName: name,
                processHint: "gemini",
                state: state,
                model: nil,
                contextTokens: nil,
                lastActivity: lastActivity ?? now
            ))
        }
        return out
    }

    private func isGeminiCommand(_ command: String) -> Bool {
        // Matches "gemini" launched directly or via node, not unrelated hits.
        let lowered = command.lowercased()
        guard !lowered.contains("grep") else { return false }
        return lowered.hasSuffix("/gemini") || lowered == "gemini"
            || lowered.contains("bin/gemini") || lowered.contains("gemini-cli")
            || lowered.contains("gemini.js")
    }

    /// Gemini CLI names per-project temp dirs with the sha256 hex of the cwd.
    private func sha256Hex(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private func newestWrite(in dir: String) -> Date? {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(atPath: dir) else { return nil }
        var newest: Date?
        for case let entry as String in enumerator {
            let full = dir + "/" + entry
            if let mtime = (try? fm.attributesOfItem(atPath: full))?[.modificationDate] as? Date {
                if newest == nil || mtime > newest! { newest = mtime }
            }
        }
        return newest
    }
}
