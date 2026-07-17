import Foundation

/// Finds the running agent process (and its TTY) for a session by matching
/// the process working directory against the session's project directory.
enum ProcessLocator {

    struct AgentProcess {
        let pid: Int
        let tty: String   // e.g. "ttys003" -> device /dev/ttys003
        var ttyDevice: String { "/dev/" + tty }
    }

    static func find(projectDir: String, hint: String) -> AgentProcess? {
        guard let psOut = Shell.run("/bin/ps", ["-axo", "pid=,tty=,command="]) else { return nil }

        for line in psOut.split(separator: "\n") {
            let parts = line.trimmingCharacters(in: .whitespaces)
                .split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
            guard parts.count == 3,
                  let pid = Int(parts[0]) else { continue }
            let tty = String(parts[1])
            let command = String(parts[2])

            guard tty.hasPrefix("ttys"),
                  command.localizedCaseInsensitiveContains(hint),
                  !command.contains("grep") else { continue }

            if cwd(ofPid: pid) == projectDir {
                return AgentProcess(pid: pid, tty: tty)
            }
        }
        return nil
    }

    static func cwd(ofPid pid: Int) -> String? {
        guard let out = Shell.run("/usr/sbin/lsof", ["-a", "-p", String(pid), "-d", "cwd", "-Fn"])
        else { return nil }
        for line in out.split(separator: "\n") where line.hasPrefix("n") {
            return String(line.dropFirst())
        }
        return nil
    }
}
