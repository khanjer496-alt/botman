import Foundation
import CoreGraphics

/// Delivers approve/deny responses to an agent's terminal.
/// Prefers tmux send-keys (no focus change needed); otherwise focuses the
/// terminal tab and synthesizes a keypress (requires Accessibility access).
enum KeystrokeSender {

    enum Response {
        case approve   // Enter (accept the highlighted "Yes" option)
        case deny      // Escape (reject / interrupt the prompt)
    }

    static func send(_ response: Response, toTTY ttyDevice: String) {
        if let pane = TerminalJumper.tmuxPane(forTTY: ttyDevice) {
            let key = (response == .approve) ? "Enter" : "Escape"
            Shell.run("/usr/bin/env", ["tmux", "send-keys", "-t", pane, key])
            return
        }

        // Fall back to focusing the tab and pressing the key for real.
        TerminalJumper.jump(toTTY: ttyDevice)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            let keyCode: CGKeyCode = (response == .approve) ? 36 /* Return */ : 53 /* Esc */
            postKey(keyCode)
        }
    }

    private static func postKey(_ keyCode: CGKeyCode) {
        let source = CGEventSource(stateID: .combinedSessionState)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        else { return }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }
}
