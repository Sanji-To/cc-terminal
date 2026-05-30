import Foundation
import SwiftTerm

final class ObservableTerminalView: LocalProcessTerminalView {
    var onOutput: ((String) -> Void)?
    var onTerminated: ((Int32?) -> Void)?

    private var outputBuffer: String = ""

    override func dataReceived(slice: ArraySlice<UInt8>) {
        super.dataReceived(slice: slice)

        var text = ""
        text.reserveCapacity(slice.count)
        for byte in slice {
            switch byte {
            case 0x0A, 0x0D:  // \n or \r → treat both as newline
                text.append("\n")
            case 0x00...0x7F:  // ASCII (including ANSI escapes)
                text.append(Character(UnicodeScalar(byte)))
            default:
                break  // Skip non-ASCII bytes (multi-byte UTF-8 is handled by super)
            }
        }

        if !text.isEmpty {
            outputBuffer.append(text)
            extractLines()
        }
    }

    private func extractLines() {
        while let newlineIndex = outputBuffer.firstIndex(of: "\n") {
            let line = String(outputBuffer[..<newlineIndex])
            outputBuffer = String(outputBuffer[outputBuffer.index(after: newlineIndex)...])
            let trimmed = line.trimmingCharacters(in: .init(charactersIn: "\r"))
                .strippingANSI()
            if !trimmed.isEmpty {
                onOutput?(trimmed)
            }
        }
    }

    override func processTerminated(_ source: LocalProcess, exitCode: Int32?) {
        if !outputBuffer.isEmpty {
            onOutput?(outputBuffer.trimmingCharacters(in: .whitespacesAndNewlines).strippingANSI())
            outputBuffer = ""
        }
        super.processTerminated(source, exitCode: exitCode)
        onTerminated?(exitCode)
    }

    func getVisibleContent(maxLines: Int = 100) -> String {
        var allLines: [String] = []
        var row = 0
        while let bufferLine = terminal.getLine(row: row), row < maxLines + terminal.rows {
            let text = bufferLine.translateToString(trimRight: true, startCol: 0, endCol: terminal.cols)
            allLines.append(text)
            row += 1
        }
        return allLines.suffix(terminal.rows).joined(separator: "\n")
    }
}

// MARK: - ANSI escape sequence stripping

/// CSI: ESC [ + parameter/intermediate bytes* + final byte (letter or @^_~)
private let csiPattern = try! Regex("\u{001B}\\[[^a-zA-Z@^_~]*[a-zA-Z@^_~]")

/// OSC: ESC ] + ... + BEL or ESC backslash
private let oscPattern = try! Regex("\u{001B}\u{005D}[^\u{0007}]*(?:\u{0007}|\u{001B}\\\u{005C})")

/// Bare ESC + single char (cursor keys, charsets etc.)
private let bareEscPattern = try! Regex("\u{001B}[A-Za-z0-9]")

/// Stray BEL characters
private let belPattern = try! Regex("\u{0007}")

/// Character + backspace: the backspace "erases" the preceding char.
/// Common in terminal echo/readline output.
private let charBackspacePattern = try! Regex(".\u{0008}")

extension String {
    func strippingANSI() -> String {
        var result = self
        result.replace(oscPattern, with: "")
        result.replace(csiPattern, with: "")
        result.replace(bareEscPattern, with: "")
        result.replace(belPattern, with: "")
        // Handle backspace-erased characters
        while result.contains("\u{0008}") {
            result.replace(charBackspacePattern, with: "")
        }
        return result
    }
}
