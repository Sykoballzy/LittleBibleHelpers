import SwiftUI

/// Resolves a (world, activity) pair and hosts the matching game template.
/// Completion is handled here in one place: record progress, celebrate.
struct GameHostView: View {
    let worldID: String
    let activityID: String

    @EnvironmentObject private var router: AppRouter

    var body: some View {
        if let pair = ContentLibrary.lookup(worldID: worldID, activityID: activityID) {
            GameScreen(world: pair.world, activity: pair.activity)
        } else {
            Color.clear
                .onAppear { router.go(.home) }
        }
    }
}

private struct GameScreen: View {
    let world: BibleWorld
    let activity: Activity

    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var audio: AudioService
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var settings: SettingsStore

    /// Bumps on every touch — restarts the helper hand's idle timer.
    @State private var touchToken = 0
    @State private var lastTouch: CGPoint?
    @State private var bursts: [SparkleBurst.Event] = []

    /// Has THIS child finished any game of this type before?
    private var isFirstPlayOfTemplate: Bool {
        let key = activity.spec.templateKey
        let done = progress.data.completedActivityIDs
        return !ContentLibrary.worlds
            .flatMap(\.activities)
            .contains { done.contains($0.id) && $0.spec.templateKey == key }
    }

    var body: some View {
        ZStack {
            WorldBackground(worldID: world.id)
            VStack(spacing: 6) {
                GameTopBar(
                    title: activity.title,
                    subtitle: activity.subtitle,
                    scripture: activity.scripture,
                    accent: world.accent,
                    onBack: { router.go(.storyHub(worldID: world.id)) },
                    onSpeak: { audio.speak(activity.introLine) }
                )
                gameBody
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .coordinateSpace(name: "game")
                    // Watches touches WITHOUT taking them from the game.
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .named("game"))
                            .onChanged { value in
                                lastTouch = value.location
                                touchToken &+= 1
                            }
                    )
                    .overlayPreferenceValue(HintAnchorKey.self) { anchors in
                        GeometryReader { proxy in
                            ZStack {
                                SparkleBurst(events: bursts)
                                HintLayer(source: anchors[.source].map { proxy[$0] },
                                          destination: anchors[.destination].map { proxy[$0] },
                                          style: activity.spec.hintStyle,
                                          isFirstPlay: isFirstPlayOfTemplate,
                                          activityToken: touchToken)
                            }
                        }
                        .allowsHitTesting(false)
                    }
            }
        }
        .onAppear { audio.speak(activity.introLine) }
        // Every correct move gets a little burst of stars where the finger was.
        .onReceive(NotificationCenter.default.publisher(for: Haptics.correctMove)) { _ in
            celebrateMove()
        }
    }

    @ViewBuilder
    private var gameBody: some View {
        switch activity.spec {
        case .matchPairs(let pool):
            MatchPairsGame(pool: pool, onComplete: finish)
        case .boardTheArk(let animals):
            BoardTheArkGame(animals: animals, onComplete: finish)
        case .count(let items, let center, let labels, let littleRange, let bigRange):
            CountGame(items: items, center: center, labels: labels,
                      range: settings.ageBand == .littleOnes ? littleRange : bigRange,
                      onComplete: finish)
        case .sequence(let steps):
            SequenceGame(steps: steps, onComplete: finish)
        case .sortClassify(let categories, let items):
            SortGame(categories: categories, items: items, onComplete: finish)
        case .actionSequence(let start, let steps):
            ActionSequenceGame(start: start, steps: steps, onComplete: finish)
        case .findIt(let items):
            FindItGame(items: items, onComplete: finish)
        case .shadowMatch(let items):
            ShadowMatchGame(items: items, onComplete: finish)
        case .deliver(let item, let source, let targets, let deliverLine):
            DeliverGame(item: item, source: source, targets: targets,
                        deliverLine: deliverLine, onComplete: finish)
        case .gather(let item, let count, let container, let scenery, let decoyGuard, let decoyLine):
            GatherGame(item: item, count: count, container: container, scenery: scenery,
                       decoyGuard: decoyGuard, decoyLine: decoyLine, onComplete: finish)
        case .giveNumber(let item, let container, let distractors, let littleRange, let bigRange):
            GiveNumberGame(item: item, container: container, distractors: distractors,
                           range: settings.ageBand == .littleOnes ? littleRange : bigRange,
                           onComplete: finish)
        case .tapColor(let regions):
            TapColorGame(regions: regions, onComplete: finish)
        case .pathway(let walker, let goal, let blocker, let prize):
            PathwayGame(walker: walker, goal: goal, blocker: blocker, prize: prize,
                        onComplete: finish)
        case .cleanUp(let surface, let tasks):
            CleanUpGame(surface: surface, tasks: tasks, onComplete: finish)
        case .coloring(let page, let seeds):
            ColoringPageGame(page: page, seeds: seeds, onComplete: finish)
        }
    }

    private func celebrateMove() {
        let point = lastTouch ?? .zero
        let event = SparkleBurst.Event(point: point)
        bursts.append(event)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            bursts.removeAll { $0.id == event.id }
        }
    }

    private func finish() {
        progress.complete(activity, in: world)
        Haptics.success()
        router.go(.celebration(worldID: world.id, activityID: activity.id))
    }
}

struct GameTopBar: View {
    let title: String
    let subtitle: String
    var scripture: String? = nil
    let accent: Color
    let onBack: () -> Void
    let onSpeak: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            RoundIconButton(systemName: "arrow.backward", color: Theme.sunny, action: onBack)
            Spacer()
            VStack(spacing: 5) {
                BannerTitle(text: title, color: accent, textSize: 26)
                Text(subtitle)
                    .font(Theme.body(18))
                    .foregroundColor(Theme.textDark)
                // For the grown-up reading along in family worship.
                if let scripture {
                    HStack(spacing: 5) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 11))
                        Text(scripture)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(Theme.textDark.opacity(0.55))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white.opacity(0.65)))
                }
            }
            Spacer()
            RoundIconButton(systemName: "speaker.wave.2.fill", color: Theme.leaf, action: onSpeak)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }
}

// MARK: - Template identity (helper hand)

extension GameSpec {
    /// Which reusable template this activity uses. "Played one matching
    /// game" counts for every matching game in every world.
    var templateKey: String {
        switch self {
        case .matchPairs: return "matchPairs"
        case .boardTheArk: return "boardTheArk"
        case .count: return "count"
        case .sequence: return "sequence"
        case .sortClassify: return "sortClassify"
        case .actionSequence: return "actionSequence"
        case .findIt: return "findIt"
        case .shadowMatch: return "shadowMatch"
        case .deliver: return "deliver"
        case .gather: return "gather"
        case .giveNumber: return "giveNumber"
        case .tapColor: return "tapColor"
        case .pathway: return "pathway"
        case .cleanUp: return "cleanUp"
        case .coloring: return "coloring"
        }
    }

    /// How the helper hand demonstrates a move in this template.
    var hintStyle: HintStyle {
        switch self {
        case .matchPairs, .boardTheArk, .tapColor, .coloring:
            return .tapThenTap
        case .count, .sequence, .findIt, .pathway:
            return .tap
        case .sortClassify, .actionSequence, .shadowMatch, .deliver, .gather,
             .giveNumber, .cleanUp:
            return .drag
        }
    }
}
