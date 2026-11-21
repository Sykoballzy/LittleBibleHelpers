import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var audio: AudioService
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ZStack {
            MeadowBackground()

            // decorative friends in the meadow
            GeometryReader { geo in
                Group {
                    ArtView(key: .sheep)
                        .frame(width: 120, height: 120)
                        .breathing()
                        .position(x: geo.size.width * 0.11, y: geo.size.height * 0.74)
                    ArtView(key: .giraffe)
                        .frame(width: 130, height: 130)
                        .breathing()
                        .position(x: geo.size.width * 0.89, y: geo.size.height * 0.70)
                    ArtView(key: .dove)
                        .frame(width: 90, height: 90)
                        .breathing(0.06)
                        .position(x: geo.size.width * 0.22, y: geo.size.height * 0.30)
                }
                .allowsHitTesting(false)
            }

            // Whose turn it is, always visible. Tap to switch children.
            if settings.hasMultipleChildren, let player = settings.activeProfile {
                VStack {
                    HStack {
                        Button {
                            router.go(.whoIsPlaying)
                        } label: {
                            HStack(spacing: 10) {
                                ProfileAvatar(gender: player.gender,
                                              color: PlayerPalette.color(for: player.id, in: settings.profiles))
                                    .frame(width: 64, height: 64)
                                Text(player.name)
                                    .font(Theme.title(26))
                                    .foregroundColor(Theme.textDark)
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 18, weight: .heavy))
                                    .foregroundColor(Theme.textDark.opacity(0.45))
                            }
                            .padding(.leading, 6)
                            .padding(.trailing, 18)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Theme.cream.opacity(0.94))
                                .shadow(color: .black.opacity(0.10), radius: 8, y: 4))
                        }
                        .buttonStyle(SquishyButtonStyle())
                        Spacer()
                    }
                    Spacer()
                }
                .padding(.leading, 24)
                .padding(.top, 18)
            }

            VStack(spacing: 30) {
                Spacer()

                VStack(spacing: 12) {
                    Text("Little Bible Helpers")
                        .font(Theme.title(58))
                        .foregroundColor(Theme.textDark)
                    HStack(spacing: 10) {
                        HeartShape().fill(Theme.coral).frame(width: 20, height: 18)
                        Text("Games to Learn and Grow")
                            .font(Theme.body(24))
                            .foregroundColor(Theme.textDark.opacity(0.8))
                        HeartShape().fill(Theme.coral).frame(width: 20, height: 18)
                    }
                }
                .padding(.horizontal, 44)
                .padding(.vertical, 26)
                .background(
                    RoundedRectangle(cornerRadius: 36, style: .continuous)
                        .fill(Theme.cream.opacity(0.92))
                        .shadow(color: .black.opacity(0.10), radius: 12, y: 6)
                )

                ChunkyButton(title: "Play", icon: "play.fill", color: Theme.leaf, size: 38) {
                    router.go(.worldMap)
                }

                Spacer()

                HStack {
                    ChunkyButton(title: "My Collection", icon: "star.fill", color: Theme.sunny, size: 21) {
                        router.go(.collection)
                    }
                    Spacer()
                    if !settings.meetingModeOn {
                        ChunkyButton(title: "Meeting Mode", icon: "moon.fill", color: Theme.berry, size: 21) {
                            settings.meetingModeOn = true
                            Haptics.soft()
                        }
                        Spacer()
                    }
                    ChunkyButton(title: "Parents", icon: "person.fill", color: Theme.sky, size: 21) {
                        router.requestGate(.openParentArea)
                    }
                }
                .padding(.horizontal, 34)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            let name = settings.cheerName
            let greeting = name.isEmpty ? "" : ", \(name)"
            // Greet each child once per session — including after a switch.
            audio.sayOnce(["Welcome to Little Bible Helpers!"],
                          fallback: "Welcome to Little Bible Helpers\(greeting)!",
                          key: "home-welcome-\(settings.activeProfile?.id.uuidString ?? "none")")
        }
    }
}
