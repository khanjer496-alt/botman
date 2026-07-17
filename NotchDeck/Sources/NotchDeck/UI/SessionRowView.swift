import SwiftUI

struct SessionRowView: View {
    let session: AgentSession

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(stateColor)
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(session.projectName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(session.state.label)
                        .foregroundStyle(stateColor)
                    Text(session.elapsed)
                        .foregroundStyle(.secondary)
                    if let tokens = session.contextTokens {
                        Text("ctx \(tokens / 1000)k")
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.system(size: 10, design: .monospaced))
            }

            Spacer(minLength: 4)

            if session.state == .waiting {
                actionButton("checkmark", tint: .green) { respond(.approve) }
                actionButton("xmark", tint: .red) { respond(.deny) }
            }
            actionButton("arrow.up.forward.square", tint: .white.opacity(0.8)) { jump() }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    private var stateColor: Color {
        switch session.state {
        case .working: return .green
        case .waiting: return .orange
        case .yourTurn: return .blue
        case .idle: return .gray
        }
    }

    private func actionButton(_ symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }

    private func respond(_ response: KeystrokeSender.Response) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let process = ProcessLocator.find(projectDir: session.projectDir) else { return }
            KeystrokeSender.send(response, toTTY: process.ttyDevice)
        }
    }

    private func jump() {
        DispatchQueue.global(qos: .userInitiated).async {
            if let process = ProcessLocator.find(projectDir: session.projectDir) {
                TerminalJumper.jump(toTTY: process.ttyDevice)
            }
        }
    }
}
