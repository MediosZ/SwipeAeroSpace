import KeyboardShortcuts
import SwiftUI

struct SettingsView: View {
    @ObservedObject private var configuration = Configuration.shared
    @Environment(\.scenePhase) private var scenePhase
    @ConfigStorage("threshold", minimum: 0.1) private var swipeThreshold: Double = 1.0
    @ConfigStorage("wrap") private var wrapWorkspace: Bool = false
    @ConfigStorage("natural") private var naturalSwipe: Bool = true
    @ConfigStorage("skip-empty") private var skipEmpty: Bool = false
    @ConfigStorage("fingers") private var fingers: String = "Three"
    @ConfigStorage("multiSwipe") private var multiSwipeEnabled: Bool = true
    @ConfigStorage("maxSteps") private var maxSteps: Int = 5
    @ConfigStorage("stepMultiplier", minimum: 0.1) private var stepMultiplier: Double = 1.0
    @ConfigStorage("swipeUpOverview") private var swipeUpOverviewEnabled: Bool = true
    @ConfigStorage("swipeUpFingers") private var swipeUpFingers: String = "Three"
    @ConfigStorage("show-empty-workspaces") private var showEmptyWorkspaces: Bool = false

    @State private var numberFormatter: NumberFormatter = {
        var nf = NumberFormatter()
        nf.numberStyle = .decimal
        return nf
    }()

    let fingerOptions = ["Three", "Four"]

    var swipeManager: SwipeManager
    @ObservedObject var socketInfo: SocketInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            if let error = configuration.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 32)
            } else if !configuration.values.isEmpty {
                Text("Settings defined in config.toml are read-only. Changes to the file are applied automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
            }

            // MARK: - Connection
            sectionHeader("Connection")
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(socketInfo.socketConnected ? .green : .red)
                    Text(socketInfo.socketConnected ? "Connected to AeroSpace" : "Not connected")
                }
                if !socketInfo.socketConnected {
                    Button("Reconnect") {
                        swipeManager.connectSocket(reconnect: true)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 16)

            sectionDivider()

            // MARK: - Horizontal Swipe
            sectionHeader("Horizontal Swipe")
            VStack(alignment: .leading, spacing: 12) {
                settingRow(
                    key: "threshold",
                    title: "Sensitivity",
                    description: "Lower values require less finger movement to switch. Default: 1.0"
                ) {
                    TextField(
                        "Sensitivity",
                        value: $swipeThreshold,
                        formatter: numberFormatter,
                        prompt: Text("1.0")
                    )
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 80)
                }

                settingRow(
                    key: "fingers",
                    title: "Number of Fingers",
                    description: "How many fingers trigger a horizontal workspace switch"
                ) {
                    Picker("", selection: $fingers) {
                        ForEach(fingerOptions, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 140)
                }

                settingRow(
                    key: "natural",
                    title: "Natural Swipe",
                    description: "Swipe direction matches finger movement, like trackpad scrolling"
                ) {
                    Toggle("", isOn: $naturalSwipe)
                        .labelsHidden()
                }

                settingRow(
                    key: "wrap",
                    title: "Wrap Around",
                    description: "Swiping past the last workspace jumps back to the first"
                ) {
                    Toggle("", isOn: $wrapWorkspace)
                        .labelsHidden()
                }

                settingRow(
                    key: "skip-empty",
                    title: "Skip Empty",
                    description: "Only land on workspaces that have windows"
                ) {
                    Toggle("", isOn: $skipEmpty)
                        .labelsHidden()
                }

                settingRow(
                    key: "multiSwipe",
                    title: "Multi-Workspace Swipe",
                    description: "Longer swipes jump multiple workspaces in one gesture"
                ) {
                    Toggle("", isOn: $multiSwipeEnabled)
                        .labelsHidden()
                }

                if multiSwipeEnabled {
                    settingRow(
                        key: "maxSteps",
                        title: "Max per Swipe: \(maxSteps)",
                        description: "Maximum number of workspaces a single swipe can jump"
                    ) {
                        Slider(
                            value: Binding(
                                get: { Double(maxSteps) },
                                set: { maxSteps = Int($0) }
                            ),
                            in: 2...9,
                            step: 1
                        )
                        .frame(maxWidth: 140)
                    }

                    settingRow(
                        key: "stepMultiplier",
                        title: "Extra Step Distance",
                        description: "Travel for each workspace after the first, relative to the first. Default: 1.0"
                    ) {
                        TextField(
                            "Extra Step Distance",
                            value: $stepMultiplier,
                            formatter: numberFormatter,
                            prompt: Text("1.0")
                        )
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 80)
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 16)

            sectionDivider()

            // MARK: - Workspace Overview
            sectionHeader("Workspace Overview")
            VStack(alignment: .leading, spacing: 12) {
                settingRow(
                    key: "swipeUpOverview",
                    title: "Enable Overview",
                    description: "Swipe up to see all workspaces and their apps"
                ) {
                    Toggle("", isOn: $swipeUpOverviewEnabled)
                        .labelsHidden()
                }

                if swipeUpOverviewEnabled {
                    settingRow(
                        key: "swipeUpFingers",
                        title: "Number of Fingers",
                        description: "How many fingers trigger the workspace overview"
                    ) {
                        Picker("", selection: $swipeUpFingers) {
                            ForEach(fingerOptions, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 140)
                    }

                    settingRow(
                        key: "show-empty-workspaces",
                        title: "Show Empty Workspaces",
                        description: "Include empty workspaces in the workspace overview"
                    ) {
                        Toggle("", isOn: $showEmptyWorkspaces)
                            .labelsHidden()
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 16)

            sectionDivider()

            // MARK: - Keyboard Shortcuts
            sectionHeader("Keyboard Shortcuts")
            VStack(alignment: .leading, spacing: 12) {
                settingRow(
                    key: "toggleOverviewShortcut",
                    title: "Workspace Overview",
                    description: "Global shortcut to show or hide the workspace overview"
                ) {
                    shortcutControl(key: "toggleOverviewShortcut", name: .toggleOverview)
                }

                settingRow(
                    key: "nextWorkspaceShortcut",
                    title: "Next Workspace",
                    description: "Global shortcut to switch to the next AeroSpace workspace"
                ) {
                    shortcutControl(key: "nextWorkspaceShortcut", name: .nextWorkspace)
                }

                settingRow(
                    key: "prevWorkspaceShortcut",
                    title: "Previous Workspace",
                    description: "Global shortcut to switch to the previous AeroSpace workspace"
                ) {
                    shortcutControl(key: "prevWorkspaceShortcut", name: .prevWorkspace)
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 16)

            sectionDivider()

            // MARK: - General
            sectionHeader("General")
            VStack(alignment: .leading, spacing: 12) {
                if configuration.fileExists {
                    Button("Reload Config") {
                        configuration.reload()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                LaunchAtLogin.Toggle {
                    Text("Launch at Login")
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 24)
        }
        .padding(.vertical, 8)
        .frame(width: 600)
        .onAppear { configuration.refreshFilePresence() }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                configuration.refreshFilePresence()
            }
        }
    }

    // MARK: - Components

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .padding(.horizontal, 32)
            .padding(.top, 16)
            .padding(.bottom, 8)
    }

    private func sectionDivider() -> some View {
        Divider()
            .padding(.horizontal, 24)
    }

    @ViewBuilder
    private func shortcutControl(key: String, name: KeyboardShortcuts.Name) -> some View {
        if let spec = configuration.values[key] as? ShortcutSpec {
            Text(spec.displayString)
                .foregroundStyle(.secondary)
        } else {
            KeyboardShortcuts.Recorder(for: name)
        }
    }

    private func settingRow<Content: View>(
        key: String? = nil,
        title: String,
        description: String,
        @ViewBuilder control: () -> Content
    ) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13))
                Text(description)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            control()
                .disabled(key.flatMap { configuration.values[$0] } != nil)
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var swipeManager = SwipeManager()
    static var previews: some View {
        SettingsView(
            swipeManager: swipeManager,
            socketInfo: swipeManager.socketInfo
        )
    }
}
