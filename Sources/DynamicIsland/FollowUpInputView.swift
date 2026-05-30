import SwiftUI

/// Compact input bar with native NSTextField and send button,
/// rendered as a single AppKit view to avoid SwiftUI focus interference.
struct FollowUpInputView: View {
    @Environment(DynamicIslandViewModel.self) private var viewModel

    var body: some View {
        NativeTextField(
            onSubmit: { text in
                viewModel.unlockInput()
                DynamicIslandManager.shared.unlockInput()
                DynamicIslandManager.shared.agentManager?.sendInputToActive(text)
                DynamicIslandManager.shared.agentManager?.sendNewlineToActive()
            },
            onFocusChange: { focused in
                if focused {
                    viewModel.lockInput()
                    DynamicIslandManager.shared.lockForInput()
                }
            }
        )
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }
}

extension Notification.Name {
    static let dynamicIslandSendInput = Notification.Name("DynamicIslandSendInput")
}
