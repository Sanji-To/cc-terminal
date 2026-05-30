import UserNotifications
import Foundation

/// Manages local macOS notifications for agent task completion and errors.
final class NotificationService: NSObject, @unchecked Sendable {
    static let shared = NotificationService()

    private var center: UNUserNotificationCenter?
    private var isAuthorized = false

    private override init() {
        super.init()
    }

    /// Must be called after the app has a bundle context
    private func ensureCenter() -> UNUserNotificationCenter? {
        if center == nil {
            // UNUserNotificationCenter requires a proper app bundle
            guard Bundle.main.bundlePath.hasSuffix(".app") else {
                print("[NotificationService] Skipping: not running in app bundle")
                return nil
            }
            center = UNUserNotificationCenter.current()
            center?.delegate = self
        }
        return center
    }

    /// Request notification permissions
    func requestAuthorization() async {
        guard let center = ensureCenter() else { return }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
        } catch {
            print("Notification authorization failed: \(error)")
        }
    }

    /// Show notification for task completion
    func notifyTaskCompleted(task: String? = nil) {
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "Task Completed"
        content.body = task ?? "The AI agent has finished its task."
        content.sound = .default
        deliver(content: content)
    }

    /// Show notification for task error
    func notifyTaskError(message: String?) {
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "Task Error"
        content.body = message ?? "The AI agent encountered an error."
        content.sound = .defaultCritical
        deliver(content: content)
    }

    /// Show notification for agent awaiting confirmation
    func notifyConfirmationNeeded(task: String?) {
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "Confirmation Needed"
        content.body = task ?? "The AI agent needs your input."
        content.sound = .default
        deliver(content: content)
    }

    /// Show custom notification
    func notify(title: String, body: String) {
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        deliver(content: content)
    }

    private func deliver(content: UNMutableNotificationContent) {
        guard let center = ensureCenter() else { return }
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil  // Immediate
        )
        center.add(request)
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound])
    }
}
