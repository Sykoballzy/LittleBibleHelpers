import SwiftUI

// MARK: - Motion pass: make the existing art feel alive
//
// Code-only "juice" on the current PNGs — no new assets. Everything stays
// calm (CLAUDE.md): slow breathing, soft squash, small star bursts. Nothing
// flashes, nothing is loud, and all of it is silent (Meeting Mode safe).
// When Rive characters arrive they replace the art inside these modifiers;
// call sites stay the same.

extension View {
    /// Slow, gentle breathing — the single biggest "it's alive" cue.
    /// Each instance gets its own rhythm so a scene never pulses in unison.
    func breathing(_ amount: CGFloat = 0.035) -> some View {
        modifier(BreathingModifier(amount: amount))
    }

    /// Toy-like reaction to a tap: squash, hop, little wiggle, soft haptic.
    func reactsToTouch(perform action: (() -> Void)? = nil) -> some View {
        modifier(TouchReactionModifier(action: action))
    }
}

private struct BreathingModifier: ViewModifier {
    let amount: CGFloat

    @State private var inhale = false
    @State private var duration = Double.random(in: 2.3...3.4)
    @State private var delay = Double.random(in: 0...1.2)

    func body(content: Content) -> some View {
        content
            // Grows up from the feet, like a real breath — not a pulse.
            .scaleEffect(x: inhale ? 1 - amount * 0.4 : 1,
                         y: inhale ? 1 + amount : 1,
                         anchor: .bottom)
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true).delay(delay)) {
                    inhale = true
                }
            }
    }
}

private struct TouchReactionModifier: ViewModifier {
    let action: (() -> Void)?

    @State private var squash = false
    @State private var hop = false
    @State private var tilt: Double = 0

    func body(content: Content) -> some View {
        content
            .scaleEffect(x: squash ? 1.12 : 1, y: squash ? 0.86 : 1, anchor: .bottom)
            .offset(y: hop ? -18 : 0)
            .rotationEffect(.degrees(tilt))
            .contentShape(Rectangle())
            .onTapGesture {
                Haptics.soft()
                action?()
                withAnimation(.easeOut(duration: 0.09)) { squash = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.45)) {
                        squash = false
                        hop = true
                    }
                    withAnimation(.easeInOut(duration: 0.12).repeatCount(3, autoreverses: true)) {
                        tilt = 6
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                        hop = false
                        tilt = 0
                    }
                }
            }
    }
}

// MARK: - Star burst on a correct move

/// A small ring of stars that drifts outward and fades from a point.
/// Driven by GameHost whenever a game reports a correct move.
struct SparkleBurst: View {
    struct Event: Identifiable, Equatable {
        let id = UUID()
        let point: CGPoint
    }

    let events: [Event]

    var body: some View {
        ZStack {
            ForEach(events) { event in
                BurstView()
                    .position(event.point)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct BurstView: View {
    @State private var spread = false

    private static let colors = [Theme.sunny, Theme.coral, Theme.sky, Theme.berry, Theme.leaf]

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * .pi
                StarShape()
                    .fill(Self.colors[i % Self.colors.count])
                    .frame(width: 20, height: 20)
                    .offset(x: spread ? CGFloat(cos(angle)) * 70 : 0,
                            y: spread ? CGFloat(sin(angle)) * 70 : 0)
                    .scaleEffect(spread ? 0.5 : 1.1)
                    .opacity(spread ? 0 : 1)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) { spread = true }
        }
    }
}
