import AppKit

/// NSApplicationDelegate that ensures the app becomes active after launch.
/// Uses NSRunningApplication + process transform for unbundled executables
/// where NSApplication.shared.activate silently fails.
final class AppDelegate: NSObject, NSApplicationDelegate, @unchecked Sendable {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Transform from background process to foreground app
        var psn = ProcessSerialNumber(highLongOfPSN: 0, lowLongOfPSN: UInt32(kCurrentProcess))
        TransformProcessType(&psn, ProcessApplicationTransformState(kProcessTransformToForegroundApplication))

        // Activate via NSRunningApplication (works for unbundled executables)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            NSRunningApplication.current.activate(
                options: [.activateIgnoringOtherApps]
            )
            DebugLog.log("[AppDelegate] activate via NSRunningApplication, isActive=\(NSApplication.shared.isActive)")
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NSRunningApplication.current.activate(
            options: [.activateIgnoringOtherApps]
        )
        return true
    }
}
