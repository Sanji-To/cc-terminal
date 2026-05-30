import SwiftUI
import SwiftTerm

/// NSViewRepresentable that wraps SwiftTerm's LocalProcessTerminalView for SwiftUI.
struct TerminalViewRepresentable: NSViewRepresentable {
    let terminalView: ObservableTerminalView

    func makeNSView(context: Context) -> ObservableTerminalView {
        terminalView
    }

    func updateNSView(_ nsView: ObservableTerminalView, context: Context) {
        // Terminal view is self-updating via its internal display mechanism
    }
}
