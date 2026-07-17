import Foundation

/// Focuses the terminal tab / tmux pane that owns a given TTY.
enum TerminalJumper {

    /// Returns true if we managed to focus something specific.
    @discardableResult
    static func jump(toTTY ttyDevice: String) -> Bool {
        // tmux pane? Focus its window/pane, then focus the client's terminal.
        if let pane = tmuxPane(forTTY: ttyDevice) {
            Shell.run("/usr/bin/env", ["tmux", "select-window", "-t", pane])
            Shell.run("/usr/bin/env", ["tmux", "select-pane", "-t", pane])
            if let clientTTY = tmuxClientTTY() {
                return focusTerminalTab(owningTTY: clientTTY) || activateAnyTerminal()
            }
            return activateAnyTerminal()
        }
        return focusTerminalTab(owningTTY: ttyDevice) || activateAnyTerminal()
    }

    // MARK: - tmux

    static func tmuxPane(forTTY ttyDevice: String) -> String? {
        guard let out = Shell.run("/usr/bin/env",
                                  ["tmux", "list-panes", "-a", "-F",
                                   "#{pane_tty} #{session_name}:#{window_index}.#{pane_index}"])
        else { return nil }
        for line in out.split(separator: "\n") {
            let parts = line.split(separator: " ", maxSplits: 1)
            if parts.count == 2, String(parts[0]) == ttyDevice {
                return String(parts[1])
            }
        }
        return nil
    }

    private static func tmuxClientTTY() -> String? {
        guard let out = Shell.run("/usr/bin/env",
                                  ["tmux", "list-clients", "-F", "#{client_tty}"]) else { return nil }
        return out.split(separator: "\n").first.map(String.init)
    }

    // MARK: - Terminal apps (AppleScript)

    private static func focusTerminalTab(owningTTY ttyDevice: String) -> Bool {
        // iTerm2
        let iterm = """
        tell application "iTerm2"
            repeat with w in windows
                repeat with t in tabs of w
                    repeat with s in sessions of t
                        if tty of s is "\(ttyDevice)" then
                            select w
                            select t
                            select s
                            activate
                            return "found"
                        end if
                    end repeat
                end repeat
            end repeat
        end tell
        return "no"
        """
        if isRunning("iTerm2"), Shell.osascript(iterm) == "found" { return true }

        // Terminal.app
        let terminal = """
        tell application "Terminal"
            repeat with w in windows
                repeat with t in tabs of w
                    if tty of t is "\(ttyDevice)" then
                        set selected tab of w to t
                        set index of w to 1
                        activate
                        return "found"
                    end if
                end repeat
            end repeat
        end tell
        return "no"
        """
        if isRunning("Terminal"), Shell.osascript(terminal) == "found" { return true }

        return false
    }

    private static func activateAnyTerminal() -> Bool {
        for app in ["iTerm2", "Ghostty", "WezTerm", "kitty", "Alacritty", "Warp", "Terminal"] {
            if isRunning(app) {
                Shell.osascript("tell application \"\(app)\" to activate")
                return true
            }
        }
        return false
    }

    private static func isRunning(_ appName: String) -> Bool {
        Shell.osascript("""
        tell application "System Events" to (name of processes) contains "\(appName)"
        """) == "true"
    }
}
