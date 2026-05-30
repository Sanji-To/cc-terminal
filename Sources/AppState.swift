import SwiftUI
import Observation

enum AgentStatus: String, Equatable, Codable {
    case idle
    case startup
    case running
    case awaitingConfirmation
    case completed
    case error

    var displayName: String {
        switch self {
        case .idle: "Idle"
        case .startup: "Starting"
        case .running: "Running"
        case .awaitingConfirmation: "Confirm"
        case .completed: "Done"
        case .error: "Error"
        }
    }

    var color: Color {
        switch self {
        case .idle: .secondary
        case .startup: .orange
        case .running: .blue
        case .awaitingConfirmation: .yellow
        case .completed: .green
        case .error: .red
        }
    }

    var sfSymbol: String {
        switch self {
        case .idle: "circle.dotted"
        case .startup: "arrow.triangle.2.circlepath"
        case .running: "circle.fill"
        case .awaitingConfirmation: "questionmark.circle.fill"
        case .completed: "checkmark.circle.fill"
        case .error: "exclamationmark.circle.fill"
        }
    }
}

enum AgentType: String, Codable, CaseIterable {
    case claudeCode = "Claude Code"
    case codex = "Codex"
    case bash = "Shell"
    case custom = "Custom"
}

struct AppSettings: Codable, Equatable {
    var claudeCodePath: String = "/usr/local/bin/claude"
    var defaultWorkingDirectory: String = NSHomeDirectory()
    var autoStartClaudeCode: Bool = false
    var showDynamicIsland: Bool = true
    var notifyOnCompletion: Bool = true
    var fontSize: Double = 13.0
    var fontName: String = "SF Mono"

    static let `default` = AppSettings()
}

@Observable
final class AppState {
    var sessions: [UUID: TerminalSession] = [:]
    var activeSessionId: UUID?
    var globalStatus: AgentStatus = .idle
    var isDynamicIslandVisible: Bool = true
    var settings: AppSettings = .default

    var activeSession: TerminalSession? {
        guard let id = activeSessionId else { return nil }
        return sessions[id]
    }

    func updateSessionStatus(_ sessionId: UUID, status: AgentStatus) {
        sessions[sessionId]?.status = status
        if sessionId == activeSessionId {
            globalStatus = status
        }
    }
}
