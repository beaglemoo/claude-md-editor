import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            // Preview banner (shown when viewing historical version)
            if let viewingCommit = appState.viewingCommit {
                PreviewBanner(
                    commit: viewingCommit,
                    onBack: { appState.exitPreview() },
                    onRevert: { appState.revertToCommit(viewingCommit) }
                )
            }

            // Editor
            MarkdownTextView(
                text: $appState.content,
                showLineNumbers: appState.showLineNumbers
            ) { newText in
                // Only allow editing when not in preview mode
                if appState.viewingCommit == nil {
                    appState.updateContent(newText)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(appState.viewingCommit != nil ? 0.85 : 1.0)

            Divider()

            // Status bar
            StatusBar(
                statusMessage: appState.statusMessage,
                hasUnsavedChanges: appState.hasUnsavedChanges,
                isLoading: appState.isLoading,
                currentVersion: appState.currentVersion,
                currentBranch: appState.currentBranch
            )

            // Version history panel
            Divider()
            CommitHistoryView(
                isExpanded: $appState.historyExpanded,
                commits: appState.commits,
                selectedCommit: appState.viewingCommit,
                onSelect: { commit in
                    appState.previewCommit(commit)
                },
                onRevert: { commit in
                    appState.revertToCommit(commit)
                }
            )
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button(action: { appState.loadFile() }) {
                    Label("Reload", systemImage: "arrow.clockwise")
                }
                .help("Reload file")
            }

            ToolbarItemGroup(placement: .primaryAction) {
                // Save
                Button(action: { appState.save() }) {
                    Label("Save", systemImage: "square.and.arrow.down")
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!appState.hasUnsavedChanges)
                .help("Save changes")

                // Commit & Push
                Button(action: { appState.commitAndPush() }) {
                    Label("Commit & Push", systemImage: "arrow.up.circle")
                }
                .disabled(appState.isLoading)
                .help("Save, commit, and push to remote")

                Divider()

                // Line numbers toggle
                Button(action: { appState.showLineNumbers.toggle() }) {
                    Label("Line Numbers", systemImage: appState.showLineNumbers ? "list.number" : "list.bullet")
                }
                .help("Toggle line numbers")

                // History toggle
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        appState.historyExpanded.toggle()
                    }
                }) {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
                .help("Toggle version history")

                // Settings
                Button(action: { appState.showSettings = true }) {
                    Label("Settings", systemImage: "gearshape")
                }
                .help("Open settings")

                if appState.isLoading {
                    ProgressView()
                        .scaleEffect(0.7)
                        .frame(width: 20, height: 20)
                }
            }
        }
        .navigationTitle(appState.fileName)
        .sheet(isPresented: $appState.showSettings) {
            SettingsView(
                isPresented: $appState.showSettings,
                configPath: $appState.configPath,
                onSave: { newPath in
                    appState.updateConfigPath(newPath)
                }
            )
        }
    }
}

// MARK: - Preview Banner

struct PreviewBanner: View {
    let commit: CommitInfo
    let onBack: () -> Void
    let onRevert: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "eye.fill")
                .foregroundColor(.purple)

            Text("Viewing v\(commit.version)")
                .font(.system(size: 12, weight: .medium))

            Text("•")
                .foregroundColor(.secondary)

            Text(commit.message)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)

            Spacer()

            Button(action: onRevert) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 10))
                    Text("Revert to this")
                        .font(.system(size: 11))
                }
                .foregroundColor(.orange)
            }
            .buttonStyle(.plain)

            Button(action: onBack) {
                HStack(spacing: 4) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                    Text("Back to current")
                        .font(.system(size: 11))
                }
                .foregroundColor(.accentColor)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.purple.opacity(0.1))
    }
}

// MARK: - Status Bar

struct StatusBar: View {
    let statusMessage: String
    let hasUnsavedChanges: Bool
    let isLoading: Bool
    let currentVersion: Int
    let currentBranch: String

    var body: some View {
        HStack(spacing: 12) {
            // Status indicator
            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusMessage)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if hasUnsavedChanges {
                Text("Unsaved changes")
                    .font(.system(size: 11))
                    .foregroundColor(.orange)
            }

            // Version badge
            if currentVersion > 0 {
                Text("v\(currentVersion)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor)
                    .clipShape(Capsule())
            }

            // Branch indicator
            HStack(spacing: 4) {
                Image(systemName: "arrow.triangle.branch")
                    .font(.system(size: 10))
                Text(currentBranch)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private var statusColor: Color {
        if isLoading {
            return .blue
        } else if hasUnsavedChanges {
            return .orange
        } else if statusMessage.starts(with: "Error") {
            return .red
        } else {
            return .green
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .frame(width: 700, height: 500)
}
