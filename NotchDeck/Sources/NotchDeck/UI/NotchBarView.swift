import SwiftUI

/// Collapsed: a notch-shaped sliver flush with the top screen edge, showing
/// state counts. Expanded (on hover): the notch grows into a session deck.
struct NotchBarView: View {
    @ObservedObject var monitor: SessionMonitor
    /// Height of the physical notch; content stays out of that region.
    let topInset: CGFloat
    let onExpandChange: (Bool) -> Void

    @State private var expanded = false

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if expanded { deck } else { sliver }
            }
            .background(
                NotchShape(radius: expanded ? 18 : 12).fill(Theme.bezel)
            )
            .overlay(
                NotchShape(radius: expanded ? 18 : 12)
                    .stroke(Theme.bezelEdge, lineWidth: 0.5)
            )
            .clipShape(NotchShape(radius: expanded ? 18 : 12))
            Spacer(minLength: 0)
        }
        .animation(.easeOut(duration: 0.22), value: expanded)
        .onHover { hovering in
            guard hovering != expanded else { return }
            expanded = hovering
            onExpandChange(hovering)
        }
    }

    // MARK: - Collapsed sliver

    private var sliver: some View {
        VStack(spacing: 0) {
            Spacer(minLength: topInset)
            HStack(spacing: 14) {
                if monitor.sessions.isEmpty {
                    Text("no agents")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textFaint)
                } else {
                    cluster(.waiting)
                    cluster(.working)
                    cluster(.yourTurn)
                }
            }
            .padding(.horizontal, 18)
            .frame(height: 26)
        }
        .frame(height: max(34, topInset + 26))
        .frame(minWidth: 150)
    }

    @ViewBuilder
    private func cluster(_ state: SessionState) -> some View {
        let n = monitor.sessions.filter { $0.state == state }.count
        if n > 0 {
            HStack(spacing: 5) {
                StateDot(color: Theme.color(for: state), pulsing: state == .working)
                Text("\(n)")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
            }
        }
    }

    // MARK: - Expanded deck

    private var deck: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 16)
                .padding(.top, topInset + 12)
                .padding(.bottom, 9)
            Rectangle().fill(Theme.hairline).frame(height: 1)

            if monitor.sessions.isEmpty {
                emptyState
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(Array(monitor.sessions.enumerated()), id: \.element.id) { index, session in
                            if index > 0 {
                                Rectangle().fill(Theme.hairline)
                                    .frame(height: 1)
                                    .padding(.leading, 16)
                            }
                            SessionRowView(session: session)
                        }
                    }
                }
                .frame(maxHeight: 300)
            }
        }
        .padding(.bottom, 10)
        .frame(width: 400)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Agents")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Text(summary)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var summary: String {
        let waiting = monitor.sessions.filter { $0.state == .waiting }.count
        if waiting > 0 { return "\(waiting) need\(waiting == 1 ? "s" : "") you" }
        let working = monitor.sessions.filter { $0.state == .working }.count
        if working > 0 { return "\(working) working" }
        return "\(monitor.sessions.count) live"
    }

    private var emptyState: some View {
        VStack(spacing: 5) {
            Text("No live sessions")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            Text("Start Claude Code in any terminal and it appears here.")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textFaint)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
    }
}
