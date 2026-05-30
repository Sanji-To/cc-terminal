import AppKit

/// A borderless NSWindow that can become key and main to accept keyboard input.
final class FloatingPanelWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
