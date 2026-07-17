import SwiftUI

/// Design tokens. The panel masquerades as an extension of the physical notch,
/// so the base is near-black tinted toward a cool hue (never pure #000).
enum Theme {
    // Surfaces
    static let bezel = Color(red: 0.051, green: 0.051, blue: 0.071)      // notch body
    static let bezelEdge = Color(red: 0.290, green: 0.290, blue: 0.360).opacity(0.35)
    static let rowHover = Color(red: 0.760, green: 0.780, blue: 0.900).opacity(0.07)
    static let hairline = Color(red: 0.760, green: 0.780, blue: 0.900).opacity(0.10)

    // Text
    static let textPrimary = Color(red: 0.930, green: 0.935, blue: 0.960)
    static let textSecondary = Color(red: 0.560, green: 0.575, blue: 0.640)
    static let textFaint = Color(red: 0.400, green: 0.410, blue: 0.470)

    // Session states
    static let working = Color(red: 0.290, green: 0.810, blue: 0.500)
    static let waiting = Color(red: 1.000, green: 0.690, blue: 0.230)
    static let yourTurn = Color(red: 0.390, green: 0.640, blue: 1.000)
    static let idle = Color(red: 0.470, green: 0.480, blue: 0.540)

    static func color(for state: SessionState) -> Color {
        switch state {
        case .working: return working
        case .waiting: return waiting
        case .yourTurn: return yourTurn
        case .idle: return idle
        }
    }
}

/// The notch silhouette: square top (flush with the screen edge),
/// rounded bottom corners.
struct NotchShape: Shape {
    var radius: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        p.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        p.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - radius),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        p.closeSubpath()
        return p
    }
}

/// A session-state dot with a soft glow; pulses while the agent is working.
struct StateDot: View {
    let color: Color
    let pulsing: Bool
    @State private var lit = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 7, height: 7)
            .shadow(color: color.opacity(lit ? 0.85 : 0.35), radius: lit ? 5 : 2)
            .opacity(pulsing && !lit ? 0.55 : 1)
            .onAppear { restart() }
            .onChange(of: pulsing) { _ in restart() }
    }

    private func restart() {
        lit = false
        guard pulsing else { return }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
            lit = true
        }
    }
}
