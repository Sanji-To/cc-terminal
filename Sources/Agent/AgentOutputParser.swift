import Foundation

/// Parses terminal output lines from Claude Code and produces AgentEvent values.
/// Uses regex patterns defined in ClaudeCodePatterns.
final class AgentOutputParser {
    /// Callback invoked when an agent event is detected
    var onEvent: ((AgentEvent) -> Void)?

    /// The last 200 output lines, for context-aware parsing
    private var recentLines: [String] = []
    private let maxRecentLines = 200

    /// Tracks time of last output to detect idle timeouts
    private(set) var lastOutputTime: Date = .now

    /// Whether the session has started
    private var sessionStarted = false

    /// Count of lines processed since last state-affecting event
    private var linesSinceLastEvent = 0

    /// Feed a single line of terminal output into the parser
    func feed(line: String) {
        lastOutputTime = .now
        recentLines.append(line)
        linesSinceLastEvent += 1

        if recentLines.count > maxRecentLines {
            recentLines.removeFirst(recentLines.count - maxRecentLines)
        }

        parseLine(line)
    }

    /// Feed multiple lines at once
    func feed(lines: [String]) {
        for line in lines {
            feed(line: line)
        }
    }

    /// Check for idle timeout (no output for a while)
    func checkIdleTimeout() -> AgentEvent? {
        let elapsed = Date().timeIntervalSince(lastOutputTime)
        if elapsed > 3.0 && linesSinceLastEvent > 10 {
            linesSinceLastEvent = 0
            return .awaitingInput
        }
        return nil
    }

    /// Reset parser state
    func reset() {
        recentLines.removeAll()
        sessionStarted = false
        linesSinceLastEvent = 0
        lastOutputTime = .now
    }

    // MARK: - Private

    private func parseLine(_ line: String) {
        // Detect session start
        if !sessionStarted && line.contains(ClaudeCodePatterns.sessionStart) {
            sessionStarted = true
            emit(.sessionStarted(version: nil))
            return
        }

        // Order matters — check specific patterns first

        // Tool execution headers
        if let toolName = ClaudeCodePatterns.extractToolName(from: line) {
            emit(.toolExecution(toolName))
            return
        }

        // Confirmation prompts
        if ClaudeCodePatterns.isConfirmation(line) {
            emit(.awaitingConfirmation(line))
            return
        }

        // Error indicators
        if ClaudeCodePatterns.isErrorIndicator(line) {
            emit(.error(line))
            return
        }

        // Completion indicators
        if ClaudeCodePatterns.isCompletedIndicator(line) {
            emit(.taskCompleted(line))
            return
        }

        // Thinking indicators
        if line.contains(ClaudeCodePatterns.thinking) ||
           line.contains(ClaudeCodePatterns.spinner) {
            emit(.thinkingStarted)
            return
        }

        // Awaiting input (prompt)
        if ClaudeCodePatterns.isAwaitingInput(line) {
            emit(.awaitingInput)
            return
        }

        // General output — emit less frequently to reduce noise
        if linesSinceLastEvent >= 5 {
            emit(.output(line))
        }
    }

    private func emit(_ event: AgentEvent) {
        linesSinceLastEvent = 0
        onEvent?(event)
    }
}
