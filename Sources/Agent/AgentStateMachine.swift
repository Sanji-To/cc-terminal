import Foundation

/// Manages the state machine transitions for an AI agent session.
/// Tracks the current state and handles state transitions with debouncing.
struct AgentStateMachine {
    private(set) var currentState: AgentStatus = .startup
    private(set) var lastTransitionTime: Date = .now
    private(set) var lastToolName: String?
    private(set) var consecutiveErrorCount: Int = 0

    /// Minimum time between certain state transitions to prevent flickering
    private let debounceInterval: TimeInterval = 0.5

    /// Number of consecutive errors before confirming error state
    private let errorThreshold: Int = 3

    mutating func transition(with event: AgentEvent) -> AgentStatus {
        let now = Date()
        let timeSinceLastTransition = now.timeIntervalSince(lastTransitionTime)

        switch event {
        case .sessionStarted:
            currentState = .startup
            consecutiveErrorCount = 0

        case .thinkingStarted:
            currentState = .running
            consecutiveErrorCount = 0

        case .toolExecution(let tool):
            currentState = .running
            lastToolName = tool
            consecutiveErrorCount = 0

        case .toolResult:
            // Stay in running state, tool results don't change state
            break

        case .awaitingInput:
            // Only transition to idle if we were running (debounced)
            if currentState == .running && timeSinceLastTransition >= debounceInterval {
                currentState = .idle
            } else if currentState == .startup {
                currentState = .idle
            }

        case .awaitingConfirmation:
            currentState = .awaitingConfirmation

        case .taskCompleted:
            currentState = .completed
            consecutiveErrorCount = 0

        case .error:
            consecutiveErrorCount += 1
            if consecutiveErrorCount >= errorThreshold {
                currentState = .error
            }

        case .thinkingCompleted:
            // Don't transition to idle immediately — wait for prompt
            break

        case .output:
            // General output doesn't change state
            break
        }

        lastTransitionTime = now
        return currentState
    }

    /// Forces a reset to idle state
    mutating func reset() {
        currentState = .idle
        consecutiveErrorCount = 0
        lastToolName = nil
        lastTransitionTime = .now
    }
}
