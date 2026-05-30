import SwiftUI

extension Color {
    static let dynamicIslandBg = Color(nsColor: .controlBackgroundColor).opacity(0.6)
    static let dynamicIslandBorder = Color.white.opacity(0.2)

    static let statusIdle = Color.gray
    static let statusStartup = Color.orange
    static let statusRunning = Color.blue
    static let statusAwaitingConfirmation = Color.yellow
    static let statusCompleted = Color.green
    static let statusError = Color.red
}
