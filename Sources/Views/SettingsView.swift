import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }
            AppearanceSettingsView()
                .tabItem {
                    Label("Appearance", systemImage: "paintpalette")
                }
        }
        .frame(width: 450, height: 300)
    }
}

struct GeneralSettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Form {
            Section("Claude Code") {
                TextField("Path", text: Binding(
                    get: { appState.settings.claudeCodePath },
                    set: { appState.settings.claudeCodePath = $0 }
                ))
                Toggle("Auto-start Claude Code", isOn: Binding(
                    get: { appState.settings.autoStartClaudeCode },
                    set: { appState.settings.autoStartClaudeCode = $0 }
                ))
            }

            Section("Dynamic Island") {
                Toggle("Show Dynamic Island", isOn: Binding(
                    get: { appState.settings.showDynamicIsland },
                    set: { appState.settings.showDynamicIsland = $0 }
                ))
                Toggle("Notify on completion", isOn: Binding(
                    get: { appState.settings.notifyOnCompletion },
                    set: { appState.settings.notifyOnCompletion = $0 }
                ))
            }
        }
        .formStyle(.grouped)
    }
}

struct AppearanceSettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Form {
            Section("Font") {
                TextField("Font Name", text: Binding(
                    get: { appState.settings.fontName },
                    set: { appState.settings.fontName = $0 }
                ))
                Slider(value: Binding(
                    get: { appState.settings.fontSize },
                    set: { appState.settings.fontSize = $0 }
                ), in: 8...24, step: 1) {
                    Text("Size: \(Int(appState.settings.fontSize))")
                }
            }
        }
        .formStyle(.grouped)
    }
}
