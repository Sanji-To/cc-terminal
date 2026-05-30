import Foundation

/// Debug logger that writes to a file in /tmp.
/// Creates the file explicitly using FileManager to avoid permission issues.
enum DebugLog {
    private static let logPath = "/tmp/ccterminal_debug.log"
    private static var initialized = false

    static func log(_ message: String) {
        let line = "[CCTerminal] \(message)\n"

        // Also print to stdout for good measure
        print(line, terminator: "")

        guard let data = line.data(using: .utf8) else { return }

        let url = URL(fileURLWithPath: logPath)

        if !initialized {
            initialized = true
            // Create/truncate the file on first call
            FileManager.default.createFile(atPath: logPath, contents: nil)
        }

        if let handle = try? FileHandle(forUpdating: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        }
    }
}
