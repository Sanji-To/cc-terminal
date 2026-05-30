import SwiftUI

/// Tab-based session switcher for multiple agent sessions.
struct TerminalTabView: View {
    @Environment(AppState.self) private var appState
    let agentManager: AgentManager

    var body: some View {
        VStack(spacing: 0) {
            // Tab bar
            tabBar

            // Active terminal content
            if let engine = agentManager.activeEngine,
               let view = engine.terminalView {
                TerminalViewRepresentable(terminalView: view)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        view.window?.makeFirstResponder(view)
                    }
            }
        }
    }

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(Array(agentManager.engines.keys), id: \.self) { sessionId in
                    if let engine = agentManager.engines[sessionId] {
                        tabButton(for: sessionId, engine: engine)
                    }
                }

                // Add new session button
                Button {
                    _ = agentManager.createSession()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 4)
        }
        .frame(height: 28)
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
                Button {
                    agentManager.destroySession(sessionId)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                isActive
                    ? RoundedRectangle(cornerRadius: 4).fill(.primary.opacity(0.1))
                    : nil
            )
        }
        .buttonStyle(.plain)
    }
}
