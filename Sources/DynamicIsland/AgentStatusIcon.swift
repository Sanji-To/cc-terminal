import SwiftUI

/// Status icon for the Dynamic Island.
/// Animations respect Reduce Motion accessibility setting.
struct AgentStatusIcon: View {
    @Environment(DynamicIslandViewModel.self) private var viewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isAnimating = false

    var body: some View {
        Group {
            switch viewModel.status {
            case .idle:        idleIcon
            case .startup:     startupIcon
            case .running:     runningIcon
            case .awaitingConfirmation: confirmationIcon
            case .completed:   completedIcon
            case .error:       errorIcon
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            isAnimating = true
        }
        .onChange(of: viewModel.status) { _, _ in
            guard !reduceMotion else { return }
            isAnimating = true
        }
    }

    // MARK: - Icons

    private var idleIcon: some View {
        Circle()
            .stroke(viewModel.statusColor, lineWidth: 1.8)
            .opacity(0.4)
    }

    private var startupIcon: some View {
        Image(systemName: "arrow.triangle.2.circlepath")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(viewModel.statusColor)
            .rotationEffect(reduceMotion ? .zero : .degrees(isAnimating ? 360 : 0))
            .animation(
                reduceMotion ? .default : .linear(duration: 2.0).repeatForever(autoreverses: false),
                value: isAnimating
            )
    }

    private var runningIcon: some View {
        Circle()
            .fill(viewModel.statusColor)
            .scaleEffect(reduceMotion ? 1.0 : (isAnimating ? 0.65 : 1.0))
            .opacity(reduceMotion ? 0.9 : (isAnimating ? 0.5 : 0.9))
            .animation(
                reduceMotion ? .default : .easeInOut(duration: 0.9).repeatForever(autoreverses: true),
                value: isAnimating
            )
    }

    private var confirmationIcon: some View {
        Image(systemName: "questionmark")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(viewModel.statusColor)
    }

    private var completedIcon: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(viewModel.statusColor)
            .scaleEffect(reduceMotion ? 1.0 : (isAnimating ? 1.2 : 1.0))
            .animation(
                reduceMotion ? .default : .spring(response: 0.35, dampingFraction: 0.6),
                value: isAnimating
            )
    }

    private var errorIcon: some View {
        Image(systemName: "exclamationmark")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(viewModel.statusColor)
    }
}
