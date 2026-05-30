import SwiftUI

/// Root view for the Dynamic Island overlay.
/// Hover expands, mouse-out collapses (with 200ms debounce),
/// clicking the input field locks the panel open.
struct DynamicIslandRootView: View {
    @Environment(DynamicIslandViewModel.self) private var viewModel

    var body: some View {
        Group {
            if viewModel.isExpanded {
                ExpandedPanelView()
                    .transition(
                        .asymmetric(
                            insertion: .opacity
                                .combined(with: .scale(scale: 0.9, anchor: .top))
                                .combined(with: .move(edge: .top)),
                            removal: .opacity
                                .combined(with: .scale(scale: 0.95, anchor: .top))
                                .animation(.easeIn(duration: 0.2))
                        )
                        .animation(.spring(response: 0.4, dampingFraction: 0.8))
                    )
            } else {
                PillView()
                    .transition(
                        .opacity
                            .combined(with: .scale(scale: 0.95))
                            .animation(.easeOut(duration: 0.25))
                    )
            }
        }
        .frame(
            width: viewModel.isExpanded
                ? viewModel.expandedSize.width
                : viewModel.collapsedSize.width,
            height: viewModel.isExpanded
                ? viewModel.expandedSize.height
                : viewModel.collapsedSize.height
        )
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: viewModel.isExpanded)
        .onHover { hovering in
            DynamicIslandManager.shared.handleHover(hovering)
        }
    }
}
