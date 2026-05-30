import SwiftUI

/// Scrollable terminal output view for the expanded Dynamic Island.
/// Monospaced text on dark background, auto-scrolls to latest output.
struct RecentOutputView: View {
    @Environment(DynamicIslandViewModel.self) private var viewModel
    @State private var displayLines: [String] = []

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                if displayLines.isEmpty {
                    emptyState
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(displayLines.enumerated()), id: \.offset) { index, line in
                            Text(line.isEmpty ? " " : line)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.primary.opacity(0.75))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(index)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
            }
            .defaultScrollAnchor(.bottom)
            .onChange(of: displayLines.count) { _, newCount in
                if newCount > 0 {
                    withAnimation {
                        proxy.scrollTo(newCount - 1, anchor: .bottom)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onReceive(NotificationCenter.default.publisher(for: .dynamicIslandOutputAppended)) { notification in
            if let lines = notification.object as? [String] {
                displayLines = Array(lines.suffix(200))
            }
        }
        .onAppear {
            displayLines = Array(viewModel.recentOutputLines.suffix(200))
        }
    }

    private var emptyState: some View {
        Text("Output will appear here...")
            .font(.system(size: 11, design: .monospaced))
            .foregroundStyle(.tertiary)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

extension Notification.Name {
    static let dynamicIslandOutputAppended = Notification.Name("DynamicIslandOutputAppended")
}
