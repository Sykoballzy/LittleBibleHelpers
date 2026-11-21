import SwiftUI

/// "Who's playing?" — shown at launch whenever the family has more than one
/// child, and from the player chip on Home. Each child taps their OWN
/// picture, so progress, stickers, difficulty, and the helper hand all
/// follow the right child. No reading needed: big pictures, one tap.
struct WhoIsPlayingView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var audio: AudioService

    @State private var appeared = false

    var body: some View {
        ZStack {
            MeadowBackground()

            VStack(spacing: 34) {
                Spacer()

                Text("Who's playing?")
                    .font(Theme.title(52))
                    .foregroundColor(Theme.textDark)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 18)
                    .background(
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .fill(Theme.cream.opacity(0.92))
                            .shadow(color: .black.opacity(0.10), radius: 12, y: 6)
                    )

                // Wraps naturally for big families; cards stay toddler-sized.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190, maximum: 230), spacing: 26)],
                          spacing: 26) {
                    ForEach(Array(settings.profiles.enumerated()), id: \.element.id) { index, profile in
                        Button {
                            choose(profile)
                        } label: {
                            PlayerCard(profile: profile, color: PlayerPalette.color(index),
                                       isCurrent: profile.id == settings.activeProfile?.id)
                        }
                        .buttonStyle(SquishyButtonStyle())
                        .scaleEffect(appeared ? 1 : 0.6)
                        .opacity(appeared ? 1 : 0)
                        .animation(.spring(response: 0.5, dampingFraction: 0.65)
                                    .delay(0.08 * Double(index)), value: appeared)
                    }
                }
                .frame(maxWidth: 900)
                .padding(.horizontal, 40)

                Spacer()
            }
        }
        .onAppear {
            appeared = true
            audio.speak("Who's playing today? Tap your picture!")
        }
    }

    private func choose(_ profile: ChildProfile) {
        Haptics.soft()
        settings.activeProfileID = profile.id
        router.go(.home)
    }
}

/// One child's big tappable card.
private struct PlayerCard: View {
    let profile: ChildProfile
    let color: Color
    let isCurrent: Bool

    var body: some View {
        VStack(spacing: 10) {
            ProfileAvatar(gender: profile.gender, color: color)
                .frame(width: 150, height: 150)
                .breathing()
            Text(profile.name)
                .font(Theme.title(30))
                .foregroundColor(Theme.textDark)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 18)
        .frame(width: 210)
        .background(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(Theme.cream)
                .shadow(color: .black.opacity(0.14), radius: 10, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .strokeBorder(color, lineWidth: isCurrent ? 6 : 3)
        )
    }
}

/// A child's picture: the boy/girl artwork on a colored circle.
struct ProfileAvatar: View {
    let gender: ChildGender
    let color: Color

    var body: some View {
        ZStack {
            Circle().fill(color.opacity(0.35))
            Circle().strokeBorder(color, lineWidth: 4)
            if let image = bundledArtImage(gender == .girl ? "art_femalechild" : "art_malechild") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(12)
            } else {
                Image(systemName: "person.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundColor(.white)
                    .padding(32)
            }
        }
    }
}

/// Stable per-child colors so a child learns "I'm the purple one."
enum PlayerPalette {
    private static let colors: [Color] = [Theme.berry, Theme.sky, Theme.coral, Theme.leaf, Theme.sunny]

    static func color(_ index: Int) -> Color {
        colors[index % colors.count]
    }

    static func color(for id: UUID?, in profiles: [ChildProfile]) -> Color {
        guard let id, let index = profiles.firstIndex(where: { $0.id == id }) else { return colors[0] }
        return color(index)
    }
}
