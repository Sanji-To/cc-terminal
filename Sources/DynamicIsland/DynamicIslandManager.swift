import SwiftUI
import AppKit

/// Manages the floating Dynamic Island overlay window.
/// Uses NSWindow (not NSPanel) to support proper keyboard input.
@MainActor
final class DynamicIslandManager: @unchecked Sendable {
    static let shared = DynamicIslandManager()

    private(set) var window: FloatingPanelWindow?
    private var hostingView: NSHostingView<AnyView>?
    private(set) var viewModel: DynamicIslandViewModel!

    private var collapseTask: Task<Void, Never>?

    /// Reference to the main window delegate for restore coordination
    var mainWindowDelegate: MainWindowDelegate?
    /// Reference to the agent manager for direct input/output routing
    weak var agentManager: AgentManager?

    private init() {
        viewModel = DynamicIslandViewModel()
        setupWindow()
    }

    // MARK: - Window Setup

    private func setupWindow() {
        let window = FloatingPanelWindow(
            contentRect: NSRect(origin: .zero, size: viewModel.collapsedSize),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isMovableByWindowBackground = false
        window.title = "Dynamic Island"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        let rootView = AnyView(
            DynamicIslandRootView()
                .environment(viewModel)
        )
        hostingView = NSHostingView(rootView: rootView)
        hostingView?.translatesAutoresizingMaskIntoConstraints = true
        window.contentView = hostingView

        self.window = window
        positionAtTopCenter()
    }

    // MARK: - Position & Sizing

    /// The anchor origin for the collapsed pill. All expand/collapse calculations
    /// use this fixed reference to prevent position drift from rapid hover/unhover.
    private var baseOrigin: NSPoint?

    private func positionAtTopCenter() {
        guard let window, let screen = NSScreen.main else { return }
        let screenFrame = screen.visibleFrame
        let margin: CGFloat = 8
        let x = screenFrame.midX - viewModel.collapsedSize.width / 2
        let y = screenFrame.maxY - viewModel.collapsedSize.height - margin
        let origin = NSPoint(x: x, y: y)
        baseOrigin = origin
        window.setFrameOrigin(origin)
    }

    func updatePanelSize(animated: Bool = true) {
        guard let window, let base = baseOrigin else { return }

        let targetSize = viewModel.isExpanded
            ? viewModel.expandedSize
            : viewModel.collapsedSize

        // Always calculate from the fixed base origin, never from the
        // current mid-animation frame. This eliminates position drift
        // when hovering rapidly.
        let origin: NSPoint
        if viewModel.isExpanded {
            origin = NSPoint(
                x: base.x - (targetSize.width - viewModel.collapsedSize.width) / 2,
                y: base.y - (targetSize.height - viewModel.collapsedSize.height)
            )
        } else {
            origin = base
        }

        let newFrame = NSRect(origin: origin, size: targetSize)

        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.35
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                ctx.allowsImplicitAnimation = true
                window.animator().setFrame(newFrame, display: true)
            }
        } else {
            window.setFrame(newFrame, display: true)
        }
    }

    // MARK: - Hover / Expand / Collapse

    /// Called from SwiftUI onHover — expands immediately, collapses with debounce
    func handleHover(_ hovering: Bool) {
        collapseTask?.cancel()

        if hovering {
            viewModel.isHovering = true
            updatePanelSize(animated: true)
        } else if !viewModel.isInputLocked {
            // Debounce collapse: wait 200ms before collapsing
            collapseTask = Task {
                try? await Task.sleep(for: .milliseconds(200))
                if Task.isCancelled { return }
                viewModel.isHovering = false
                updatePanelSize(animated: true)
            }
        }
    }

    /// Lock the panel open for text input
    func lockForInput() {
        viewModel.lockInput()
        updatePanelSize(animated: true)
        window?.makeKeyAndOrderFront(nil)
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
    }

    /// Unlock and possibly collapse
    func unlockInput() {
        viewModel.unlockInput()
        if !viewModel.isHovering {
            updatePanelSize(animated: true)
        }
    }

    // MARK: - Visibility

    func show() {
        DebugLog.log("[DI-Mgr] show() — ordering front and activating")
        positionAtTopCenter()
        window?.orderFront(nil)
        window?.makeKey()
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
        viewModel.isVisible = true
        DebugLog.log("[DI-Mgr] show() done — isKey=\(window?.isKeyWindow ?? false), isVisible=\(window?.isVisible ?? false)")
    }

    func hide() {
        window?.orderOut(nil)
        viewModel.isVisible = false
    }

    /// Restore the main terminal window and hide the Dynamic Island
    func restoreMainWindow() {
        mainWindowDelegate?.restoreMainWindow()
    }

    // MARK: - State Updates

    func updateStatus(_ status: AgentStatus, task: String?) {
        viewModel.updateStatus(status, task: task)
    }

    func appendOutput(_ line: String) {
        viewModel.appendOutput(line)
    }
}
