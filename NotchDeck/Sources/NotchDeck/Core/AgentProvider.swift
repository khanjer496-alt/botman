import Foundation

/// One detector per agent CLI. Each scan returns the currently-live sessions
/// it can see on disk. All detection is local file/process inspection of the
/// subscription CLIs the user is already signed into; no APIs, no keys.
protocol AgentProvider {
    var name: String { get }
    func scan() -> [AgentSession]
}

enum ScanTuning {
    /// Sessions with no writes for this long are considered gone.
    static let staleAfter: TimeInterval = 15 * 60
    /// File written within this window means the agent is actively working.
    static let workingWindow: TimeInterval = 8
}
