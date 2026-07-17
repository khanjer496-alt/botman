import Foundation

enum SessionState: String {
    case working      // agent is actively streaming/writing
    case waiting      // a tool call is pending approval (permission prompt)
    case yourTurn     // agent finished its turn, waiting for the user
    case idle         // no recent activity

    var label: String {
        switch self {
        case .working:  return "Working"
        case .waiting:  return "Needs approval"
        case .yourTurn: return "Your turn"
        case .idle:     return "Idle"
        }
    }
}

struct AgentSession: Identifiable, Equatable {
    let id: String            // session id (transcript file name)
    let transcriptPath: String
    let projectDir: String    // cwd of the agent
    let agentName: String     // "Claude Code", "Codex", "Gemini CLI"
    let processHint: String   // substring that identifies the CLI process ("claude", "codex", "gemini")
    var state: SessionState
    var model: String?
    var contextTokens: Int?   // approximate current context size
    var lastActivity: Date

    var projectName: String {
        (projectDir as NSString).lastPathComponent
    }

    var elapsed: String {
        let secs = Int(Date().timeIntervalSince(lastActivity))
        if secs < 60 { return "\(secs)s" }
        if secs < 3600 { return "\(secs / 60)m" }
        return "\(secs / 3600)h\((secs % 3600) / 60)m"
    }
}
