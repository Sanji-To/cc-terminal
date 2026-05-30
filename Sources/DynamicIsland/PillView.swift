import SwiftUI

/// Collapsed Dynamic Island pill — compact agent status display.
/// Tap to restore main window, hover to expand.
struct PillView: View {
    @Environment(DynamicIslandViewModel.self) private var viewModel
    @State private var isPressed = false

    var body: some View {
        HStack(spacing: 8) {
            AgentStatusIcon()
                .frame(width: 14, height: 14)

            Text(viewModel.statusText)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.primary)

            Spacer(minLength: 4)

            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 3)
        )
        .overlay(
            Capsule()
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
        .overlay(
            Capsule()
                .stroke(viewModel.statusColor.opacity(0.45), lineWidth: 1.5)
        )
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isPressed)
        .onTapGesture {
            DynamicIslandManager.shared.restoreMainWindow()
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}
