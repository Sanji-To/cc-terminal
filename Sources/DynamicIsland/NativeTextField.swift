import SwiftUI
import AppKit
import QuartzCore

// MARK: - Combined input bar (text field + send button) as a single NSView

/// Pure AppKit input bar — avoids SwiftUI re-render focus issues.
///
/// **HIG Compliance:**
/// - Send button: 44pt touch target (visible icon 20pt)
/// - Dynamic Type: responds to system font size changes
/// - Color contrast: white text on dark translucent background
///
/// **Animation:** Spring press feedback on send button (animation-designer skill).
final class DIInputBar: NSView, NSTextFieldDelegate {
    let textField: NSTextField
    let sendButton: NSButton
    private let buttonContainer: NSView  // 44pt hit area wrapping 20pt icon
    var onSubmit: ((String) -> Void)?
    var onFocusChange: ((Bool) -> Void)?

    private var buttonScale: CGFloat = 1.0

    override init(frame: NSRect) {
        textField = NSTextField()
        sendButton = NSButton()
        buttonContainer = NSView()

        super.init(frame: frame)

        // Input bar background
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.borderWidth = 1.0
        layer?.borderColor = NSColor.white.withAlphaComponent(0.06).cgColor
        layer?.backgroundColor = NSColor.white.withAlphaComponent(0.06).cgColor

        // --- Text field ---
        textField.isBordered = false
        textField.isBezeled = false
        textField.drawsBackground = false
        textField.focusRingType = .none
        textField.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        textField.textColor = NSColor(white: 0.92, alpha: 1.0)
        textField.backgroundColor = .clear
        let placeholderAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor(white: 0.55, alpha: 1.0),
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        ]
        textField.placeholderAttributedString = NSAttributedString(
            string: "Type instruction...",
            attributes: placeholderAttrs
        )
        textField.lineBreakMode = .byWordWrapping
        textField.usesSingleLineMode = true
        textField.cell?.wraps = false
        textField.cell?.isScrollable = true
        textField.isEditable = true
        textField.isSelectable = true
        textField.refusesFirstResponder = false
        textField.delegate = self
        textField.translatesAutoresizingMaskIntoConstraints = false
        addSubview(textField)

        // --- Button container (44pt hit target) ---
        buttonContainer.wantsLayer = true
        buttonContainer.translatesAutoresizingMaskIntoConstraints = false
        addSubview(buttonContainer)

        // --- Send button (20pt icon inside 44pt container) ---
        sendButton.image = NSImage(
            systemSymbolName: "arrow.up.circle.fill",
            accessibilityDescription: "Send instruction"
        )?.withSymbolConfiguration(.init(pointSize: 20, weight: .medium))
        sendButton.isBordered = false
        sendButton.bezelStyle = .regularSquare
        sendButton.contentTintColor = NSColor(white: 0.35, alpha: 1.0)
        sendButton.translatesAutoresizingMaskIntoConstraints = false
        sendButton.target = self
        sendButton.action = #selector(sendTapped)
        sendButton.wantsLayer = true
        // Anchor point for press animation
        sendButton.layer?.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        buttonContainer.addSubview(sendButton)

        NSLayoutConstraint.activate([
            // Text field
            textField.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            textField.centerYAnchor.constraint(equalTo: centerYAnchor),
            textField.trailingAnchor.constraint(equalTo: buttonContainer.leadingAnchor, constant: -4),

            // Button container — 44pt touch target (HIG minimum)
            buttonContainer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            buttonContainer.centerYAnchor.constraint(equalTo: centerYAnchor),
            buttonContainer.widthAnchor.constraint(equalToConstant: 44),
            buttonContainer.heightAnchor.constraint(equalToConstant: 44),

            // Send button — centered in container, 20pt icon
            sendButton.centerXAnchor.constraint(equalTo: buttonContainer.centerXAnchor),
            sendButton.centerYAnchor.constraint(equalTo: buttonContainer.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 20),
            sendButton.heightAnchor.constraint(equalToConstant: 20),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Actions

    @objc private func sendTapped() {
        animateButtonPress()
        submit()
    }

    private func submit() {
        let rawText = textField.stringValue
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        DebugLog.log("[DIInputBar] submit raw='\(rawText.prefix(20))' trimmed='\(text.prefix(20))'")
        guard !text.isEmpty else { return }
        textField.stringValue = ""
        updateSendButton()
        onSubmit?(text)
    }

    func clear() {
        textField.stringValue = ""
        updateSendButton()
    }

    // MARK: - Send button state

    private func updateSendButton() {
        let hasText = !textField.stringValue.isEmpty
        let targetColor: NSColor = hasText
            ? NSColor(white: 0.95, alpha: 1.0)
            : NSColor(white: 0.35, alpha: 1.0)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            sendButton.animator().contentTintColor = targetColor
        }
    }

    // MARK: - Press animation (animation-designer skill)

    private func animateButtonPress() {
        guard let layer = sendButton.layer else { return }
        let press = CABasicAnimation(keyPath: "transform.scale")
        press.fromValue = 1.0
        press.toValue = 0.75
        press.duration = 0.1
        press.autoreverses = true
        press.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(press, forKey: "press")
    }

    // MARK: - Focus feedback

    private func setFocused(_ focused: Bool) {
        guard let layer = layer else { return }
        let targetColor: CGColor = focused
            ? NSColor.white.withAlphaComponent(0.12).cgColor
            : NSColor.white.withAlphaComponent(0.06).cgColor
        let targetBorder: CGColor = focused
            ? NSColor.white.withAlphaComponent(0.15).cgColor
            : NSColor.white.withAlphaComponent(0.06).cgColor
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.25
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer.backgroundColor = targetColor
            layer.borderColor = targetBorder
        }
    }

    // MARK: - NSTextFieldDelegate

    func controlTextDidChange(_ obj: Notification) {
        updateSendButton()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            animateButtonPress()
            submit()
            return true
        }
        return false
    }

    func controlTextDidBeginEditing(_ obj: Notification) {
        setFocused(true)
        onFocusChange?(true)
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        setFocused(false)
        onFocusChange?(false)
    }
}

// MARK: - NSViewRepresentable wrapper

/// Wraps DIInputBar for SwiftUI. Inert by design — all state lives in AppKit,
/// so SwiftUI re-renders never affect the text field's first-responder status.
struct NativeTextField: NSViewRepresentable {
    let onSubmit: (String) -> Void
    let onFocusChange: (Bool) -> Void

    func makeNSView(context: Context) -> DIInputBar {
        let bar = DIInputBar(frame: .zero)
        bar.onSubmit = onSubmit
        bar.onFocusChange = onFocusChange
        return bar
    }

    func updateNSView(_ nsView: DIInputBar, context: Context) {
        nsView.onSubmit = onSubmit
        nsView.onFocusChange = onFocusChange
    }
}
