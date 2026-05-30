import SwiftUI
import Observation

@Observable
final class DynamicIslandViewModel {
    var isHovering = false
    var isInputLocked = false
    var isEditing = false
    var status: AgentStatus = .idle
    var currentTask: String?
    var recentOutputLines: [String] = []
    var statusMessage: String = "Ready"
    var isVisible = true

    var isExpanded: Bool { isHovering || isInputLocked }

    var collapsedSize: CGSize { CGSize(width: 140, height: 44) }
    var expandedSize: CGSize { CGSize(width: 340, height: 420) }

    var statusColor: Color { status.color }

    var statusText: String {
        if let task = currentTask {
            return "\(status.displayName): \(task)"
        }
        return status.displayName
    }

    var recentOutput: String {
        recentOutputLines.joined(separator: "\n")
    }

    func updateStatus(_ newStatus: AgentStatus, task: String?) {
        status = newStatus
        currentTask = task
        switch newStatus {
        case .idle:         statusMessage = "Ready"
        case .startup:      statusMessage = "Starting agent..."
        case .running:      statusMessage = task ?? "Running..."
        case .awaitingConfirmation: statusMessage = "Needs confirmation"
        case .completed:    statusMessage = task ?? "Completed"
        case .error:        statusMessage = "Error"
        }
    }

    func appendOutput(_ line: String) {
        DebugLog.log("[DI-VM] appendOutput (total: \(recentOutputLines.count + 1)): \(line.prefix(80))")

        recentOutputLines.append(line)
        if recentOutputLines.count > 200 {
            recentOutputLines.removeFirst(20)
        }
        NotificationCenter.default.post(
            name: .dynamicIslandOutputAppended,
            object: recentOutputLines
        )
    }

    func unlockInput() {
        isInputLocked = false
        isEditing = false
    }

    func lockInput() {
        isInputLocked = true
        isEditing = true
    }

    func reset() {
        isHovering = false
        isInputLocked = false
        isEditing = false
        status = .idle
        currentTask = nil
        recentOutputLines = []
        statusMessage = "Ready"
    }
}
