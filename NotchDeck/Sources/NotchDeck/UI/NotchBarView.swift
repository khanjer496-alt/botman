import SwiftUI

/// Collapsed: a slim pill under the notch with status counts.
/// Expanded (on hover): a card listing every live session with actions.
struct NotchBarView: View {
    @ObservedObject var monitor: SessionMonitor
    let onExpandChange: (Bool) -> Void

    @State private var expanded = false

    var body: some View {
        VStack(spacing: 0) {
            pill
            if expanded {
                sessionList
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .onHover { hovering in
            guard hovering != expanded else { return }
            expanded = hovering
            onExpandChange(hovering)
        }
    }

    // MARK: - Collapsed pill

    private var pill: some View {
        HStack(spacing: 10) {
            countBadge(color: .orange, count: count(.waiting), symbol: "hand.raised.fill")
            countBadge(color: .green, count: count(.working), symbol: "gearshape.2.fill")
            countBadge(color: .blue, count: count(.yourTurn), symbol: "bubble.left.fill")
            if monitor.sessions.isEmpty {
                Text("no agents")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 26)
        .background(
            Capsule().fill(Color.black.opacity(0.92))
        )
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.12)))
        .padding(.top, 2)
    }

    private func count(_ state: SessionState) -> Int {
        monitor.sessions.filter { $0.state == state }.count
    }

    @ViewBuilder
    private func countBadge(color: Color, count: Int, symbol: String) -> some View {
        if count > 0 {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 9))
                    .foregroundStyle(color)
                Text("\(count)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - Expanded card

    private var sessionList: some View {
        VStack(alignment: .leading, spacing: 6) {
            if monitor.sessions.isEmpty {
                Text("No active agent sessions")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(monitor.sessions) { session in
                            SessionRowView(session: session)
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12))
        )
        .padding(.top, 6)
        .padding(.horizontal, 8)
    }
}
