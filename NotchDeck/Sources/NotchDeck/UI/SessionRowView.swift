import SwiftUI

/// One session: hairline-separated full-width row. Approve/deny stay visible
/// whenever a prompt is pending; jump reveals on hover.
struct SessionRowView: View {
    let session: AgentSession
    @State private var hovered = false

    var body: some View {
        HStack(spacing: 10) {
            StateDot(color: Theme.color(for: session.state),
                     pulsing: session.state == .working)

            VStack(alignment: .leading, spacing: 2.5) {
                Text(session.projectName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 0) {
                    Text(session.state.label)
                        .foregroundStyle(Theme.color(for: session.state))
                    Text("  ·  \(session.agentName)")
                        .foregroundStyle(Theme.textSecondary)
                    if let tokens = session.contextTokens {
                        Text("  ·  \(tokens / 1000)k ctx")
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            if session.state == .waiting {
                action("checkmark", tint: Theme.working, help: "Approve (Enter)") {
                    respond(.approve)
                }
                action("xmark", tint: Theme.textSecondary, help: "Deny (Esc)") {
                    respond(.deny)
                }
            }

            if hovered {
                action("arrow.up.forward", tint: Theme.textPrimary, help: "Jump to terminal") {
                    jump()
                }
            } else if session.state != .waiting {
                Text(session.elapsed)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.textFaint)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .contentShape(Rectangle())
        .background(hovered ? Theme.rowHover : .clear)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: hovered)
    }

    private func action(_ symbol: String, tint: Color, help: String,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Theme.rowHover))
                .overlay(Circle().stroke(Theme.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func respond(_ response: KeystrokeSender.Response) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let process = ProcessLocator.find(projectDir: session.projectDir,
                                                    hint: session.processHint) else { return }
            KeystrokeSender.send(response, toTTY: process.ttyDevice)
        }
    }

    private func jump() {
        DispatchQueue.global(qos: .userInitiated).async {
            if let process = ProcessLocator.find(projectDir: session.projectDir,
                                                 hint: session.processHint) {
                TerminalJumper.jump(toTTY: process.ttyDevice)
            }
        }
    }
}
