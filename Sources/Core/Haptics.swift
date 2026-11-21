import UIKit

/// Gentle, silent feedback — safe even in Meeting Mode.
enum Haptics {
    /// Posted on every success haptic — GameHost turns it into a star
    /// burst, so games get celebration without per-game code.
    static let correctMove = Notification.Name("LBHCorrectMove")

    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        NotificationCenter.default.post(name: correctMove, object: nil)
    }

    static func gentleError() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
