import Foundation

/// Events produced by parsing agent terminal output.
enum AgentEvent: Equatable {
    case sessionStarted(version: String?)
    case awaitingInput
    case thinkingStarted
    case thinkingCompleted
    case toolExecution(String)       // tool name, e.g. "Bash", "Read", "Edit"
    case toolResult(String)          // truncated result
    case taskCompleted(String?)      // optional description
    case error(String)
    case awaitingConfirmation(String)
    case output(String)              // general output line
}
