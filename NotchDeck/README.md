# NotchDeck

A free, open-source macOS menu-bar/notch panel that monitors your AI coding
agents so you can stay in flow while they work. An original implementation
inspired by the *category* of notch-based agent monitors — no third-party code
or assets are used.

A slim pill sits under your Mac's notch showing live counts of agent sessions.
Hover it to expand a card listing every session with one-click actions.

## Features

- **Live session monitoring** — detects running Claude Code sessions by
  watching `~/.claude/projects/**/*.jsonl` transcripts. No config, fully local,
  no cloud, no telemetry.
- **State at a glance** — each session shows one of four states:
  - 🟢 **Working** — the agent is actively streaming
  - 🟠 **Needs approval** — a tool call is pending your permission
  - 🔵 **Your turn** — the agent finished and is waiting for you
  - ⚪ **Idle** — no recent activity
- **Approve / deny from the panel** — ✓ sends Enter (accept), ✕ sends Escape
  (reject) to the agent's terminal. Uses `tmux send-keys` when the agent runs
  in tmux (no focus stealing); otherwise focuses the tab and synthesizes the
  keypress.
- **Jump to terminal** — ↗ focuses the exact tab/pane running that agent.
  Supports iTerm2 and Terminal.app tab-level jumping, tmux pane selection, and
  app-level activation for Ghostty, WezTerm, kitty, Alacritty, and Warp.
- **Sound alert** — plays a chime when a session transitions from working to
  needing your attention.
- **Context gauge** — shows each session's approximate current context size
  (e.g. `ctx 84k`) and time since last activity.
- **Menu bar extra** — toggle the panel or quit from the status item.

## Requirements

- macOS 13+ (Apple Silicon or Intel)
- Xcode Command Line Tools (`xcode-select --install`) — for `swift build`

## Build & install

```sh
cd NotchDeck
make install   # builds NotchDeck.app and copies it to /Applications
open /Applications/NotchDeck.app
```

Or just `make run` to build and launch in place.

## Permissions (one-time)

macOS will prompt for these the first time each feature is used:

1. **Automation** — allow NotchDeck to control iTerm2 / Terminal / System
   Events (for jumping to tabs). Prompted automatically.
2. **Accessibility** — needed only for the synthesized-keypress fallback when
   an agent is *not* in tmux. Grant under
   *System Settings → Privacy & Security → Accessibility → + → NotchDeck.app*.

If you run agents inside tmux, approve/deny works with no special permissions.

## How state detection works

NotchDeck tails the last ~256 KB of each active transcript:

- file written in the last few seconds → **Working**
- a `tool_use` block with no matching `tool_result` → **Needs approval**
- last entry is an assistant text message → **Your turn**
- sessions untouched for 15+ minutes disappear from the panel

To respond to a prompt, it finds the `claude` process whose working directory
matches the session, resolves its TTY via `ps`/`lsof`, and delivers the
keystroke via tmux or the focused terminal.

## Extending to other agents

`SessionMonitor.scanClaudeCode()` is the only Claude-specific code path. Add a
sibling `scanX()` that yields `AgentSession` values (e.g. from
`~/.codex/sessions`) and append its results in `scan()`.

## Known limitations (v0.1)

- Approve always chooses the *default highlighted* option (Enter); numbered
  option selection isn't implemented yet.
- Tab-level jump targets iTerm2 and Terminal.app; other terminals get
  app-level activation only.
- State inference is heuristic — a long-running tool with no output can
  briefly read as "Needs approval".
