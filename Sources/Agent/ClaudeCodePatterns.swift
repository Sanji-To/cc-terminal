import Foundation

/// Regex patterns for detecting Claude Code output states.
/// Uses string-based Regex init for maximum compatibility.
enum ClaudeCodePatterns {

    // MARK: - Patterns (lazily compiled)

    static let sessionStart: Regex<Substring> = try! Regex("Claude Code")
    static let prompt: Regex<Substring> = try! Regex(">\\s*$")
    static let emptyPrompt: Regex<Substring> = try! Regex("^\\s*>\\s*$")
    static let thinking: Regex<Substring> = try! Regex("Thinking")
    static let spinner: Regex<Substring> = try! Regex("[\\u2800-\\u28FF]")  // Braille range

    /// Tool headers: "## Bash", "## Read", "## Edit", "## Write"
    static let toolHeader: Regex<(Substring, Substring)> = try! Regex("^##\\s+(\\w+)")

    /// Confirmation prompts
    static let confirmation: Regex<Substring> = try! Regex("\\[y/N\\]|\\[Yes/No\\]|\\(y/n\\)|Proceed\\?")

    /// Permission prompts
    static let permission: Regex<Substring> = try! Regex("Do you want to proceed|Allow this (?:tool|command)")

    /// Success indicators
    static let success: Regex<Substring> = try! Regex("✅|Finished|Complet(?:ed?|e)|Done|Task completed")

    /// Error indicators
    static let error: Regex<Substring> = try! Regex("Error:|Something went wrong|Failed|fatal:|cannot|unable to|command not found|No such file")

    /// Exit code errors
    static let exitCodeError: Regex<Substring> = try! Regex("exit code [1-9]")

    // MARK: - Helper Functions

    /// Determines if a line indicates the agent is actively running
    static func isRunningIndicator(_ line: String) -> Bool {
        line.contains(toolHeader) ||
        line.contains(thinking) ||
        line.contains(spinner)
    }

    /// Determines if a line indicates the agent is awaiting input
    static func isAwaitingInput(_ line: String) -> Bool {
        line.contains(prompt) || line.contains(emptyPrompt)
    }

    /// Determines if a line indicates a completed state
    static func isCompletedIndicator(_ line: String) -> Bool {
        line.contains(success)
    }

    /// Determines if a line indicates an error
    static func isErrorIndicator(_ line: String) -> Bool {
        line.contains(error) || line.contains(exitCodeError)
    }

    /// Determines if a line is a confirmation prompt
    static func isConfirmation(_ line: String) -> Bool {
        line.contains(confirmation) || line.contains(permission)
    }

    /// Extracts tool name from a tool header line
    static func extractToolName(from line: String) -> String? {
        if let match = line.firstMatch(of: toolHeader) {
            return String(match.1)
        }
        return nil
    }
}
