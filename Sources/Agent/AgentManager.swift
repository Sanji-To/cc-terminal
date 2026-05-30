import Foundation
import Observation

/// Manages agent sessions — creating, destroying, and routing I/O.
@Observable
final class AgentManager {
    private(set) var engines: [UUID: TerminalEngine] = [:]
    private(set) var activeEngineId: UUID?

    /// The output parser shared across sessions (or per-session, depending on needs)
    private var parsers: [UUID: AgentOutputParser] = [:]
    private var stateMachines: [UUID: AgentStateMachine] = [:]

    var onStateChange: ((UUID, AgentStatus, String?) -> Void)?

    /// Create a new agent session and return its ID
    func createSession(
        name: String = "Claude Code",
        agentType: AgentType = .claudeCode,
        workingDirectory: String = NSHomeDirectory()
    ) -> UUID {
        let session = TerminalSession(
            name: name,
            agentType: agentType,
            workingDirectory: workingDirectory
        )

        let engine = TerminalEngine(session: session)
        let parser = AgentOutputParser()
        let stateMachine = AgentStateMachine()

        // Wire up output parsing
        engine.onOutput = { [weak self] line in
            self?.handleOutput(sessionId: session.id, line: line)
        }

        engine.onStatusChange = { [weak self] status in
            self?.onStateChange?(session.id, status, nil)
        }

        _ = engine.createTerminalView()
        engines[session.id] = engine
        parsers[session.id] = parser
        stateMachines[session.id] = stateMachine
        activeEngineId = session.id

        // Start Claude Code or shell
        if agentType == .claudeCode {
            engine.startClaudeCode()
        } else {
            engine.startShell()
        }

        return session.id
    }

    /// Destroy a session
    func destroySession(_ id: UUID) {
        engines[id]?.terminate()
        engines.removeValue(forKey: id)
        parsers.removeValue(forKey: id)
        stateMachines.removeValue(forKey: id)

        if activeEngineId == id {
            activeEngineId = engines.keys.first
        }
    }

    /// Switch to a different active session
    func switchToSession(_ id: UUID) {
        guard engines[id] != nil else { return }
        activeEngineId = id
    }

    /// Send input to a specific session
    func sendInput(_ text: String, to sessionId: UUID) {
        engines[sessionId]?.sendInput(text)
    }

    /// Send input to the active session
    func sendInputToActive(_ text: String) {
        guard let id = activeEngineId else { return }
        sendInput(text, to: id)
    }

    /// Send a newline (execute command) to the active session
    func sendNewlineToActive() {
        guard let id = activeEngineId else { return }
        engines[id]?.sendNewline()
    }

    /// Get the terminal view for a session
    func terminalView(for sessionId: UUID) -> ObservableTerminalView? {
        engines[sessionId]?.terminalView
    }

    /// Get the active engine
    var activeEngine: TerminalEngine? {
        guard let id = activeEngineId else { return nil }
        return engines[id]
    }

    /// Get current state for a session
    func state(for sessionId: UUID) -> AgentStatus {
        stateMachines[sessionId]?.currentState ?? .idle
    }

    // MARK: - Private

    private func handleOutput(sessionId: UUID, line: String) {
        DebugLog.log("[AgentMgr] handleOutput called: \(line.prefix(80))")
        Task { @MainActor in
            DebugLog.log("[AgentMgr] MainActor task — calling DI.appendOutput")
            DynamicIslandManager.shared.appendOutput(line)
        }

        guard let parser = parsers[sessionId],
              var stateMachine = stateMachines[sessionId] else { return }

        parser.feed(line: line)

        let newState = evaluateState(
            parser: parser,
            stateMachine: &stateMachine,
            line: line
        )

        if newState != stateMachines[sessionId]?.currentState {
            let toolName = stateMachine.lastToolName
            onStateChange?(sessionId, newState, toolName)
        }

        stateMachines[sessionId] = stateMachine
    }

    private func evaluateState(
        parser: AgentOutputParser,
        stateMachine: inout AgentStateMachine,
        line: String
    ) -> AgentStatus {
        // Check for tool execution
        if let toolName = ClaudeCodePatterns.extractToolName(from: line) {
            return stateMachine.transition(with: .toolExecution(toolName))
        }

        // Check for confirmation
        if ClaudeCodePatterns.isConfirmation(line) {
            return stateMachine.transition(with: .awaitingConfirmation(line))
        }

        // Check for error
        if ClaudeCodePatterns.isErrorIndicator(line) {
            return stateMachine.transition(with: .error(line))
        }

        // Check for completion
        if ClaudeCodePatterns.isCompletedIndicator(line) {
            return stateMachine.transition(with: .taskCompleted(line))
        }

        // Check for thinking
        if line.contains(ClaudeCodePatterns.thinking) ||
           line.contains(ClaudeCodePatterns.spinner) {
            return stateMachine.transition(with: .thinkingStarted)
        }

        // Check for awaiting input
        if ClaudeCodePatterns.isAwaitingInput(line) {
            return stateMachine.transition(with: .awaitingInput)
        }

        // Check idle timeout
        if let event = parser.checkIdleTimeout() {
            return stateMachine.transition(with: event)
        }

        return stateMachine.currentState
    }
}
