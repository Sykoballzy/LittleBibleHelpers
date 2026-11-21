import AVFoundation
import SwiftUI

/// Narration + (future) sound effects. Silent by default in Meeting Mode.
/// Recorded narration: any line with a bundled clip (see NarrationClips and
/// NARRATION_CLIPS.csv) plays in the recorded voice; anything not yet
/// recorded falls back to the system voice. Drop clips in, no code changes.
final class AudioService: ObservableObject {
    private let synthesizer = AVSpeechSynthesizer()
    private let settings: SettingsStore
    private var spokenOnce = Set<String>()
    private var clipPlayer: AVQueuePlayer?

    init(settings: SettingsStore) {
        self.settings = settings
        // .ambient: respects the mute switch and never interrupts other audio.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func speak(_ line: String) {
        say([line])
    }

    /// Speaks a line built from pieces ("Two" + "elephants" + "Up the ramp
    /// they go!"). When EVERY piece has a recorded clip, the clips play back
    /// to back in the recorded voice. Otherwise the whole line falls back to
    /// the system voice — never a mix of two voices in one sentence.
    /// `fallback` is what the system voice says instead (e.g. with the
    /// child's name, which can't be prerecorded).
    func say(_ parts: [String], fallback: String? = nil) {
        guard settings.narrationEnabled, !settings.meetingModeOn else { return }
        let pieces = parts.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !pieces.isEmpty else { return }
        stop()

        let urls = pieces.compactMap(NarrationClips.url(for:))
        if urls.count == pieces.count {
            let player = AVQueuePlayer(items: urls.map { AVPlayerItem(url: $0) })
            clipPlayer = player
            player.play()
            return
        }

        let utterance = AVSpeechUtterance(string: fallback ?? pieces.joined(separator: " "))
        utterance.rate = 0.42
        utterance.pitchMultiplier = 1.12
        utterance.voice = Self.narrationVoice
        synthesizer.speak(utterance)
    }

    /// Speaks a line at most once per app session (welcome lines, hints).
    func speakOnce(_ line: String, key: String) {
        sayOnce([line], key: key)
    }

    func sayOnce(_ parts: [String], fallback: String? = nil, key: String) {
        guard !spokenOnce.contains(key) else { return }
        spokenOnce.insert(key)
        say(parts, fallback: fallback)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        clipPlayer?.pause()
        clipPlayer?.removeAllItems()
        clipPlayer = nil
    }

    private static let narrationVoice: AVSpeechSynthesisVoice? = {
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        return english.first { $0.quality == .enhanced } ?? AVSpeechSynthesisVoice(language: "en-US")
    }()
}

/// Maps a spoken line to its recorded clip file.
///
/// File name = "vo_" + a readable slug + "_" + an 8-hex FNV-1a hash of the
/// normalized text. Normalizing (lowercase, a–z/0–9 only, single spaces)
/// means "Lion!" and "lion" share one clip. tools/narration_clips.py uses
/// the SAME rule to generate NARRATION_CLIPS.csv — keep them in sync.
///
/// Clips live in Resources/Narration/ as .m4a (or .mp3).
enum NarrationClips {
    private static var cache: [String: URL?] = [:]

    static func normalize(_ text: String) -> String {
        var out = ""
        var lastWasSpace = true
        for scalar in text.lowercased().unicodeScalars {
            let v = scalar.value
            let isAlnum = (v >= 97 && v <= 122) || (v >= 48 && v <= 57)
            if isAlnum {
                out.unicodeScalars.append(scalar)
                lastWasSpace = false
            } else if !lastWasSpace {
                out.append(" ")
                lastWasSpace = true
            }
        }
        return out.trimmingCharacters(in: .whitespaces)
    }

    static func fileName(for text: String) -> String {
        let norm = normalize(text)
        var hash: UInt32 = 0x811C9DC5
        for byte in norm.utf8 {
            hash ^= UInt32(byte)
            hash = hash &* 0x0100_0193
        }
        let slug = String(norm.replacingOccurrences(of: " ", with: "_").prefix(40))
        return "vo_\(slug)_\(String(format: "%08x", hash))"
    }

    static func url(for text: String) -> URL? {
        let name = fileName(for: text)
        if let hit = cache[name] { return hit }
        var found: URL?
        for ext in ["m4a", "mp3"] {
            if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Narration")
                ?? Bundle.main.url(forResource: name, withExtension: ext) {
                found = url
                break
            }
        }
        cache[name] = found
        return found
    }
}
