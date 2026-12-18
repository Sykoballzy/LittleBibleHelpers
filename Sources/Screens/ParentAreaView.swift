import SwiftUI

struct ParentAreaView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var progress: ProgressStore

    @State private var showResetConfirm = false
    @State private var newChildName = ""
    @State private var newChildGender: ChildGender = .girl
    @State private var profilePendingDelete: ChildProfile?

    var body: some View {
        ZStack {
            Theme.cream.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    RoundIconButton(systemName: "arrow.backward", color: Theme.sunny) {
                        router.go(.home)
                    }
                    Spacer()
                    Text("Parent Area")
                        .font(Theme.title(34))
                        .foregroundColor(Theme.textDark)
                    Spacer()
                    Color.clear.frame(width: 64, height: 64)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        childCard
                        settingsCard
                        progressCard
                        aboutCard
                    }
                    .padding(24)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .alert("Reset all progress?", isPresented: $showResetConfirm) {
            Button("Reset", role: .destructive) { progress.resetAll() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Completed activities and the sticker collection will start over.")
        }
    }

    private var childCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Your children")

            if settings.profiles.isEmpty {
                Text("Add a child to start their own sticker collection.")
                    .font(Theme.body(17))
                    .foregroundColor(Theme.textDark.opacity(0.6))
            }

            ForEach(settings.profiles) { profile in
                HStack(spacing: 12) {
                    Button {
                        settings.activeProfileID = profile.id
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: settings.activeProfileID == profile.id
                                  ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 24))
                                .foregroundColor(settings.activeProfileID == profile.id
                                                 ? Theme.leaf : Theme.textDark.opacity(0.3))
                            Text(profile.name)
                                .font(Theme.body(20))
                                .foregroundColor(Theme.textDark)
                            Text(profile.gender.label)
                                .font(Theme.body(15))
                                .foregroundColor(Theme.textDark.opacity(0.5))
                        }
                    }
                    .buttonStyle(SquishyButtonStyle())

                    Spacer()

                    Button {
                        profilePendingDelete = profile
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 18))
                            .foregroundColor(Theme.coral.opacity(0.8))
                    }
                    .buttonStyle(SquishyButtonStyle())
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(settings.activeProfileID == profile.id
                              ? Theme.leaf.opacity(0.12) : Theme.cream)
                )
            }

            HStack(spacing: 12) {
                TextField("New child's name", text: $newChildName)
                    .font(Theme.body(20))
                    .foregroundColor(Theme.textDark)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Theme.cream)
                    )
                    .autocorrectionDisabled()

                ForEach(ChildGender.allCases) { gender in
                    Button {
                        newChildGender = gender
                    } label: {
                        Text(gender.label)
                            .font(Theme.body(17))
                            .foregroundColor(newChildGender == gender ? .white : Theme.textDark)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                Capsule().fill(newChildGender == gender ? Theme.leaf : Theme.creamDeep)
                            )
                    }
                    .buttonStyle(SquishyButtonStyle())
                }

                Button {
                    let name = newChildName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    settings.addProfile(name: name, gender: newChildGender)
                    newChildName = ""
                } label: {
                    Text("Add")
                        .font(Theme.body(18))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Theme.sky))
                }
                .buttonStyle(SquishyButtonStyle())
            }

            Text("Each child keeps their own progress and sticker collection. Tap a name to switch who's playing — their name is used to cheer them on, and Boy/Girl chooses their look in the walking games.")
                .font(.system(size: 15, design: .rounded))
                .foregroundColor(Theme.textDark.opacity(0.6))
        }
        .softCard()
        .alert("Remove \(profilePendingDelete?.name ?? "this child")?",
               isPresented: Binding(
                   get: { profilePendingDelete != nil },
                   set: { if !$0 { profilePendingDelete = nil } }
               )) {
            Button("Remove", role: .destructive) {
                if let profile = profilePendingDelete {
                    progress.deleteProfileData(profile.id)
                    settings.removeProfile(profile.id)
                }
                profilePendingDelete = nil
            }
            Button("Cancel", role: .cancel) { profilePendingDelete = nil }
        } message: {
            Text("Their progress and sticker collection will be deleted.")
        }
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("Settings")

            Toggle(isOn: $settings.narrationEnabled) {
                Text("Narration").font(Theme.body(20)).foregroundColor(Theme.textDark)
            }
            .tint(Theme.leaf)

            Toggle(isOn: $settings.soundEffectsEnabled) {
                Text("Sound effects").font(Theme.body(20)).foregroundColor(Theme.textDark)
            }
            .tint(Theme.leaf)

            Toggle(isOn: $settings.meetingModeOn) {
                Text("Meeting Mode").font(Theme.body(20)).foregroundColor(Theme.textDark)
            }
            .tint(Theme.berry)

            Text("Meeting Mode silences all narration and sounds, keeps the screen awake, and requires the grown-up question to turn off. For full protection against your child leaving the app, also turn on Guided Access (Settings → Accessibility → Guided Access) and triple-click the top button when handing over the iPad.")
                .font(.system(size: 15, design: .rounded))
                .foregroundColor(Theme.textDark.opacity(0.6))

            sectionTitle(settings.activeProfile.map { "\($0.name)'s age" } ?? "Child's age")

            HStack(spacing: 12) {
                ForEach(AgeBand.allCases) { band in
                    Button {
                        settings.ageBand = band
                    } label: {
                        Text(band.label)
                            .font(Theme.body(18))
                            .foregroundColor(settings.ageBand == band ? .white : Theme.textDark)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                Capsule().fill(settings.ageBand == band ? Theme.leaf : Theme.creamDeep)
                            )
                    }
                    .buttonStyle(SquishyButtonStyle())
                }
            }

            Text("The age setting adjusts difficulty — how many pairs to match, how high to count. Each child has their own; select a child above to change theirs.")
                .font(.system(size: 15, design: .rounded))
                .foregroundColor(Theme.textDark.opacity(0.6))
        }
        .softCard()
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Progress")

            ForEach(ContentLibrary.worlds.filter(\.isAvailable)) { world in
                HStack {
                    Text(world.title)
                        .font(Theme.body(19))
                        .foregroundColor(Theme.textDark)
                    Spacer()
                    Text("\(progress.completedCount(in: world)) of \(world.activities.count) activities")
                        .font(Theme.body(17))
                        .foregroundColor(Theme.textDark.opacity(0.6))
                }
            }

            Button {
                showResetConfirm = true
            } label: {
                Text("Reset progress")
                    .font(Theme.body(17))
                    .foregroundColor(Theme.coral)
            }
            .padding(.top, 4)
        }
        .softCard()
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("About")

            Text("Little Bible Helpers is an independent educational app created for families. It is not produced or endorsed by, or affiliated with, any religious organization. All artwork, narration, and content are original.")
                .font(.system(size: 15, design: .rounded))
                .foregroundColor(Theme.textDark.opacity(0.65))

            Text("Offline · No ads · No purchases · No accounts · No data collection")
                .font(Theme.body(15))
                .foregroundColor(Theme.leaf)

            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"))")
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(Theme.textDark.opacity(0.45))
        }
        .softCard()
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Theme.body(23))
            .foregroundColor(Theme.textDark)
    }
}
