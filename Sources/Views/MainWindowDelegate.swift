import AppKit
import SwiftUI

/// Delegate for the main terminal window that intercepts minimize
/// to transition to the Dynamic Island overlay instead of the Dock.
@MainActor
final class MainWindowDelegate: NSObject, NSWindowDelegate, @unchecked Sendable {
    private weak var window: NSWindow?

    init(window: NSWindow) {
        self.window = window
        super.init()
    }

    /// Intercept minimize (yellow button / Cmd+M): hide window → show Dynamic Island
    func windowWillMiniaturize(_ notification: Notification) {
        if let window = notification.object as? NSWindow {
            window.orderOut(nil)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            DynamicIslandManager.shared.show()
        }
    }

    /// Restore main window from Dynamic Island
    func restoreMainWindow() {
        DynamicIslandManager.shared.hide()
        // Clear any residual minimize state, then show the window
        window?.deminiaturize(nil)
        window?.makeKeyAndOrderFront(nil)
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.window?.makeFirstResponder(self.window?.contentView?.subviews.first)
        }
    }
}
