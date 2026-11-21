import SwiftUI

// MARK: - The "show me" helper hand
//
// Every game teaches itself WITHOUT sound or reading: a friendly ghost hand
// demonstrates the next correct move.
//
//   • First time a child plays a game TYPE (per child — Scarlett's progress
//     never turns it off for a visiting cousin): the hand appears ~2s in,
//     and again after ~4s of no touches.
//   • Every other time: the hand only appears after ~8s of no touches, so a
//     child who is thinking isn't interrupted and an expert never sees it.
//   • It is pure visuals — works the same in Meeting Mode.
//
// Games opt in with two modifiers on the views that matter right now:
//     .hint(.source, when: isNextItem)        // what to touch / pick up
//     .hint(.destination, when: isItsSpot)    // where it goes (drag games)
// GameHost reads them and draws the hand. Game logic is untouched.

enum HintRole: Hashable {
    case source
    case destination
}

/// How the hand demonstrates the move.
enum HintStyle {
    /// Tap the source.
    case tap
    /// Press the source, carry it to the destination, let go.
    case drag
    /// Tap the source, then tap the destination (matching pairs).
    case tapThenTap
    /// Rub back and forth over the source (cleaning).
    case scrub
}

struct HintAnchorKey: PreferenceKey {
    static var defaultValue: [HintRole: Anchor<CGRect>] = [:]

    static func reduce(value: inout [HintRole: Anchor<CGRect>],
                       nextValue: () -> [HintRole: Anchor<CGRect>]) {
        // First tagged view in layout order wins — games tag "the next one".
        value.merge(nextValue()) { current, _ in current }
    }
}

extension View {
    /// Marks this view as what the helper hand should point at right now.
    /// Place it after `.frame(...)` and before `.position(...)` / `.offset(...)`.
    func hint(_ role: HintRole, when active: Bool = true) -> some View {
        // transform (not plain anchorPreference) so chained .hint calls and
        // tagged child views are merged, never overwritten.
        transformAnchorPreference(key: HintAnchorKey.self, value: .bounds) { value, anchor in
            if active && value[role] == nil {
                value[role] = anchor
            }
        }
    }
}

/// Draws the hand over the game. Restarts its timer whenever the child
/// touches the screen (`activityToken`) or the next target changes.
struct HintLayer: View {
    let source: CGRect?
    let destination: CGRect?
    let style: HintStyle
    /// True until this child has finished one game of this type.
    let isFirstPlay: Bool
    let activityToken: Int

    /// Latest target rects, read fresh at each demo. (A reference box, so a
    /// running timer never uses stale positions and gentle idle animations —
    /// bobbing, pulsing — don't keep restarting the timer.)
    private final class LiveTargets {
        var source: CGRect?
        var destination: CGRect?
    }

    @State private var live = LiveTargets()
    @State private var handPoint: CGPoint = .zero
    @State private var handOpacity: Double = 0
    @State private var pressed = false
    @State private var demosShown = 0

    /// Restart only on a touch, or when a target appears/disappears.
    private struct Trigger: Equatable {
        let token: Int
        let hasSource: Bool
    }

    var body: some View {
        let _ = updateLive()
        HelperHand(pressed: pressed)
            // Fingertip sits at the top-left of the symbol; nudge so the
            // TIP lands on the target, not the palm.
            .position(x: handPoint.x + 22, y: handPoint.y + 30)
            .opacity(handOpacity)
            .allowsHitTesting(false)
            .task(id: Trigger(token: activityToken, hasSource: source != nil)) {
                await runHints()
            }
    }

    private func updateLive() {
        live.source = source
        live.destination = destination
    }

    @MainActor
    private func runHints() async {
        hide()
        while !Task.isCancelled {
            let wait: Double
            if isFirstPlay {
                wait = demosShown == 0 ? 2.0 : 4.0
            } else {
                wait = 8.0
            }
            guard await pause(wait) else { return }
            // Show the move twice, then rest and watch again.
            for _ in 0..<2 {
                guard let source = live.source else { break }
                guard await demonstrate(from: source, to: live.destination) else { return }
                guard await pause(0.5) else { return }
            }
            demosShown += 1
        }
    }

    @MainActor
    private func demonstrate(from source: CGRect, to destination: CGRect?) async -> Bool {
        let start = CGPoint(x: source.midX, y: source.midY)
        // Glide in from just below-right, so the hand is noticed.
        handPoint = CGPoint(x: start.x + 50, y: start.y + 60)
        pressed = false
        withAnimation(.easeOut(duration: 0.45)) {
            handOpacity = 0.92
            handPoint = start
        }
        guard await pause(0.5) else { return false }

        switch style {
        case .tap:
            guard await press() else { return false }
            guard await pause(0.15) else { return false }
            guard await press() else { return false }

        case .drag:
            guard let destination else {
                guard await press() else { return false }
                break
            }
            withAnimation(.easeInOut(duration: 0.15)) { pressed = true }
            guard await pause(0.25) else { return false }
            withAnimation(.easeInOut(duration: 1.1)) {
                handPoint = CGPoint(x: destination.midX, y: destination.midY)
            }
            guard await pause(1.15) else { return false }
            withAnimation(.easeInOut(duration: 0.15)) { pressed = false }
            guard await pause(0.25) else { return false }

        case .tapThenTap:
            guard await press() else { return false }
            if let destination {
                withAnimation(.easeInOut(duration: 0.7)) {
                    handPoint = CGPoint(x: destination.midX, y: destination.midY)
                }
                guard await pause(0.75) else { return false }
                guard await press() else { return false }
            }

        case .scrub:
            withAnimation(.easeInOut(duration: 0.15)) { pressed = true }
            for i in 0..<4 {
                let dx: CGFloat = i.isMultiple(of: 2) ? 36 : -36
                withAnimation(.easeInOut(duration: 0.28)) {
                    handPoint = CGPoint(x: start.x + dx, y: start.y + (i.isMultiple(of: 2) ? 10 : -10))
                }
                guard await pause(0.3) else { return false }
            }
            withAnimation(.easeInOut(duration: 0.15)) { pressed = false; handPoint = start }
            guard await pause(0.2) else { return false }
        }

        withAnimation(.easeIn(duration: 0.3)) { handOpacity = 0 }
        return await pause(0.35)
    }

    @MainActor
    private func press() async -> Bool {
        withAnimation(.easeInOut(duration: 0.14)) { pressed = true }
        guard await pause(0.18) else { return false }
        withAnimation(.easeInOut(duration: 0.14)) { pressed = false }
        return await pause(0.18)
    }

    private func hide() {
        handOpacity = 0
        pressed = false
    }

    /// Sleeps; returns false if the child touched (task cancelled).
    private func pause(_ seconds: Double) async -> Bool {
        do {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            return true
        } catch {
            return false
        }
    }
}

/// The hand itself: big, soft, white with a warm outline — friendly, not
/// a cursor. Squashes slightly when "pressing".
struct HelperHand: View {
    let pressed: Bool

    var body: some View {
        ZStack {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 66, weight: .regular))
                .foregroundColor(Theme.outline.opacity(0.85))
                .offset(x: 2, y: 3)
                .blur(radius: 0.5)
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 62, weight: .regular))
                .foregroundColor(.white)
        }
        .shadow(color: .black.opacity(0.25), radius: 6, y: 4)
        .overlay(alignment: .topLeading) {
            // Little "tap" ripple at the fingertip.
            Circle()
                .strokeBorder(Color.white, lineWidth: 4)
                .frame(width: 44, height: 44)
                .offset(x: -14, y: -14)
                .scaleEffect(pressed ? 1.0 : 0.3)
                .opacity(pressed ? 0.9 : 0)
        }
        .scaleEffect(pressed ? 0.86 : 1.0)
    }
}
