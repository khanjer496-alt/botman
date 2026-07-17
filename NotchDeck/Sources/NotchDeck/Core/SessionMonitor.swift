import Foundation
import AppKit
import Combine

/// Polls every registered agent provider and publishes live sessions.
final class SessionMonitor: ObservableObject {
    @Published private(set) var sessions: [AgentSession] = []

    private let providers: [AgentProvider] = [
        ClaudeCodeProvider(),
        CodexProvider(),
        GeminiProvider(),
    ]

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
        let found = providers.flatMap { $0.scan() }

        // Alert when a session newly needs the user's attention.
        for session in found {
            if (session.state == .waiting || session.state == .yourTurn),
               previousStates[session.id] == .working {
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
}
