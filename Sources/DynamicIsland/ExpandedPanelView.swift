import SwiftUI

/// Expanded Dynamic Island panel — header, output, and input bar.
/// HIG: restore button has 44pt touch target. Color contrast meets WCAG.
struct ExpandedPanelView: View {
    @Environment(DynamicIslandViewModel.self) private var viewModel

    var body: some View {
        VStack(spacing: 0) {
            headerView

            Divider()
                .background(.white.opacity(0.08))

            RecentOutputView()

            Divider()
                .background(.white.opacity(0.08))

            FollowUpInputView()
        }
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.25), radius: 16, x: 0, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(viewModel.statusColor.opacity(0.4), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var headerView: some View {
        HStack(spacing: 10) {
            AgentStatusIcon()
                .frame(width: 18, height: 18)

            VStack(alignment: .leading, spacing: 1) {
                Text(viewModel.status.displayName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                if let task = viewModel.currentTask {
                    Text(task)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // HIG: 44pt touch target
            Button {
                DynamicIslandManager.shared.restoreMainWindow()
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
            .help("Restore terminal window")
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 10)
    }
}
