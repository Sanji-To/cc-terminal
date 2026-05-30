import Foundation
import SwiftTerm
import Observation

/// Manages the lifecycle of a terminal session — creates the PTY,
/// launches the child process, and coordinates I/O.
@Observable
final class TerminalEngine {
    private(set) var terminalView: ObservableTerminalView?
    var session: TerminalSession
    private(set) var isRunning = false

    /// Output lines captured from the terminal, for UI consumption
    private(set) var recentOutputLines: [String] = []

    var onStatusChange: ((AgentStatus) -> Void)?
    var onOutput: ((String) -> Void)?
    var onTerminated: ((Int32?) -> Void)?

    init(session: TerminalSession) {
        self.session = session
    }

    /// Creates the LocalProcessTerminalView and starts the shell/process
    func createTerminalView() -> ObservableTerminalView {
        let view = ObservableTerminalView(frame: .zero)
        view.processDelegate = self
        view.configureNativeColors()

        view.onOutput = { [weak self] line in
            self?.handleOutput(line)
        }

        view.onTerminated = { [weak self] exitCode in
            self?.isRunning = false
            self?.session.status = .completed
            self?.onStatusChange?(.completed)
            self?.onTerminated?(exitCode)
        }

        terminalView = view
        return view
    }

    func startShell() {
        guard let view = terminalView else { return }
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        view.startProcess(executable: shell, args: ["-l"])
        isRunning = true
        session.status = .idle
        onStatusChange?(.idle)
    }

    func startClaudeCode() {
        guard let view = terminalView else { return }
        let claudePath = findClaudeCode()
        view.startProcess(
            executable: claudePath,
            args: [],
            currentDirectory: session.workingDirectory
        )
        isRunning = true
        session.status = .startup
        onStatusChange?(.startup)
    }

    func sendInput(_ text: String) {
        guard let view = terminalView, isRunning else { return }
        DebugLog.log("[TerminalEngine] sendInput '\(text.prefix(40))'")
        let data = ArraySlice(text.utf8)
        view.send(source: view, data: data)
    }

    func sendNewline() {
        sendInput("\r")
    }

    func terminate() {
        terminalView?.terminate()
        isRunning = false
    }

    func resize(cols: Int, rows: Int) {
        guard let view = terminalView else { return }
        var size = winsize(
            ws_row: UInt16(rows),
            ws_col: UInt16(cols),
            ws_xpixel: 0,
            ws_ypixel: 0
        )
        _ = PseudoTerminalHelpers.setWinSize(
            masterPtyDescriptor: view.process.childfd,
            windowSize: &size
        )
    }

    func getVisibleContent() -> String {
        terminalView?.getVisibleContent() ?? ""
    }

    // MARK: - Private

    private func handleOutput(_ line: String) {
        recentOutputLines.append(line)
        if recentOutputLines.count > 500 {
            recentOutputLines.removeFirst(100)
        }
        DebugLog.log("[Engine] handleOutput has onOutput=\(onOutput != nil): \(line.prefix(80))")
        onOutput?(line)
    }

    private func findClaudeCode() -> String {
        let paths = [
            "/usr/local/bin/claude",
            "/opt/homebrew/bin/claude",
            "\(NSHomeDirectory())/.local/bin/claude",
            "\(NSHomeDirectory())/.nvm/versions/node/*/bin/claude"
        ]
        let fileManager = FileManager.default
        for path in paths {
            // Handle glob pattern
            if path.contains("*") {
                let dir = (path as NSString).deletingLastPathComponent
                if let contents = try? fileManager.contentsOfDirectory(atPath: dir) {
                    for item in contents {
                        let fullPath = "\(dir)/\(item)/bin/claude"
                        if fileManager.isExecutableFile(atPath: fullPath) {
                            return fullPath
                        }
                    }
                }
            } else if fileManager.isExecutableFile(atPath: path) {
                return path
            }
        }
        // Fallback: search PATH
        return "claude"
    }
}

// MARK: - LocalProcessTerminalViewDelegate

extension TerminalEngine: LocalProcessTerminalViewDelegate {
    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {
        session.name = "\(session.agentType.rawValue) [\(newCols)x\(newRows)]"
    }

    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {
        if !title.isEmpty {
            session.name = title
        }
    }

    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {
        if let dir = directory {
            session.workingDirectory = dir
        }
    }

    func processTerminated(source: TerminalView, exitCode: Int32?) {
        isRunning = false
        session.status = exitCode == 0 ? .completed : .error
        onStatusChange?(session.status)
        onTerminated?(exitCode)
    }
}
