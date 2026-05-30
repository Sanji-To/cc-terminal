import SwiftUI

struct MainWindowView: View {
    @Environment(AppState.self) private var appState
    @State private var agentManager = AgentManager()
    @State private var inputText: String = ""
    @State private var hasInitialized = false
    @State private var windowDelegate: MainWindowDelegate?

    var body: some View {
        VStack(spacing: 0) {
            toolbarView

            if let engine = agentManager.activeEngine,
               let view = engine.terminalView {
                TerminalViewRepresentable(terminalView: view)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                setupView
            }
        }
        .background(Color.black)
        .onAppear {
            initializeApp()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .dynamicIslandSendInput)
        ) { notification in
            if let text = notification.object as? String {
                agentManager.sendInputToActive(text)
                agentManager.sendNewlineToActive()
            }
        }
    }

    // MARK: - Toolbar

    private var toolbarView: some View {
        HStack(spacing: 10) {
            // New session buttons
            Menu {
                Button("Shell") {
                    _ = agentManager.createSession(
                        name: "Shell", agentType: .bash
                    )
                }
                Button("Claude Code") {
                    _ = agentManager.createSession(
                        name: "Claude Code", agentType: .claudeCode
                    )
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .medium))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            // Tab switcher
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(Array(agentManager.engines.keys), id: \.self) { sessionId in
                        if let engine = agentManager.engines[sessionId] {
                            tabButton(for: sessionId, engine: engine)
                        }
                    }
                }
            }
            .frame(height: 28)

            Spacer()

            // Status indicator
            HStack(spacing: 4) {
                Circle()
                    .fill(agentManager.activeEngine?.session.status.color ?? .gray)
                    .frame(width: 8, height: 8)
                Text(agentManager.activeEngine?.session.status.displayName ?? "Ready")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
    }

    private func tabButton(for sessionId: UUID, engine: TerminalEngine) -> some View {
        let isActive = sessionId == agentManager.activeEngineId

        return Button {
            agentManager.switchToSession(sessionId)
        } label: {
            HStack(spacing: 4) {
                Circle()
                    .fill(engine.session.status.color)
                    .frame(width: 6, height: 6)
                Text(engine.session.name)
                    .font(.system(size: 11))
                    .lineLimit(1)
                if agentManager.engines.count > 1 {
                    Button {
                        agentManager.destroySession(sessionId)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 7))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(isActive ? AnyShapeStyle(.primary.opacity(0.15)) : AnyShapeStyle(.clear))
            )
        }
        .buttonStyle(.plain)
    }

    private var setupView: some View {
        VStack(spacing: 20) {
            Image(systemName: "terminal")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("cc-terminal")
                .font(.title2)
            Text("AI Agent Terminal")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Button("Start Shell") {
                    _ = agentManager.createSession(
                        name: "Shell", agentType: .bash
                    )
                }
                .buttonStyle(.bordered)

                Button("Start Claude Code") {
                    _ = agentManager.createSession(
                        name: "Claude Code", agentType: .claudeCode
                    )
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Initialization

    private func initializeApp() {
        guard !hasInitialized else { return }
        hasInitialized = true

        // Activate app — critical for receiving keyboard events
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
        DebugLog.log("[MainWindow] initializeApp — app activated, isActive=\(NSApplication.shared.isActive)")

        // Request notification permission
        Task {
            await NotificationService.shared.requestAuthorization()
        }

        // Set up main window delegate for minimize → Dynamic Island transition
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard let mainWindow = NSApplication.shared.windows.first(where: {
                !($0 is FloatingPanelWindow)
            }) else { return }
            let delegate = MainWindowDelegate(window: mainWindow)
            mainWindow.delegate = delegate
            self.windowDelegate = delegate
            DynamicIslandManager.shared.mainWindowDelegate = delegate
            DynamicIslandManager.shared.agentManager = agentManager
        }

        // Start default session
        let session = agentManager.createSession(
            name: "Shell",
            agentType: .bash,
            workingDirectory: appState.settings.defaultWorkingDirectory
        )

        appState.activeSessionId = session

        // Wire agent state changes to Dynamic Island and notifications
        setupAgentObserver()

        // Focus terminal after window is ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            focusTerminal()
        }

        // Auto-start Claude Code if configured
        if appState.settings.autoStartClaudeCode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                startClaudeCodeSession()
            }
        }
    }

    private func focusTerminal() {
        guard let engine = agentManager.activeEngine,
              let view = engine.terminalView else {
            DebugLog.log("[MainWindow] focusTerminal FAILED — no engine or view")
            return
        }
        DebugLog.log("[MainWindow] focusTerminal view.window=\(view.window != nil ? "YES" : "nil"), isKey=\(view.window?.isKeyWindow ?? false), acceptsFirst=\(view.acceptsFirstResponder)")
        view.window?.makeKeyAndOrderFront(nil)
        let result = view.window?.makeFirstResponder(view) ?? false
        DebugLog.log("[MainWindow] focusTerminal makeFirstResponder result=\(result), isKey=\(view.window?.isKeyWindow ?? false)")
    }

    private func setupAgentObserver() {
        // Poll agent state and update Dynamic Island + notifications
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [agentManager] _ in
            Task { @MainActor in
                guard let activeId = agentManager.activeEngineId else { return }
                let state = agentManager.state(for: activeId)
                let engine = agentManager.engines[activeId]

                DynamicIslandManager.shared.updateStatus(
                    state,
                    task: engine?.session.lastTaskDescription
                )

                appState.updateSessionStatus(activeId, status: state)

                switch state {
                case .completed:
                    NotificationService.shared.notifyTaskCompleted(
                        task: engine?.session.lastTaskDescription
                    )
                case .error:
                    NotificationService.shared.notifyTaskError(
                        message: "Agent encountered an error"
                    )
                case .awaitingConfirmation:
                    NotificationService.shared.notifyConfirmationNeeded(
                        task: engine?.session.lastTaskDescription
                    )
                default:
                    break
                }
            }
        }
    }

    private func startClaudeCodeSession() {
        let session = agentManager.createSession(
            name: "Claude Code",
            agentType: .claudeCode,
            workingDirectory: appState.settings.defaultWorkingDirectory
        )
        appState.activeSessionId = session
    }
}
