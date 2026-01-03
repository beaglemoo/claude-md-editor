import SwiftUI

@main
struct ClaudeConfigEditorApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 600, minHeight: 450)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .saveItem) {
                Button("Save") {
                    appState.save()
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!appState.hasUnsavedChanges)
            }

            CommandGroup(after: .appSettings) {
                Button("Settings...") {
                    appState.showSettings = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

@MainActor
class AppState: ObservableObject {
    // File state
    @Published var content: String = ""
    @Published var originalContent: String = ""
    @Published var hasUnsavedChanges: Bool = false

    // UI state
    @Published var statusMessage: String = "Ready"
    @Published var isLoading: Bool = false
    @Published var showLineNumbers: Bool = true
    @Published var historyExpanded: Bool = false
    @Published var showSettings: Bool = false
    @Published var viewingCommit: CommitInfo? = nil  // Non-nil when previewing a historical version

    // Git state
    @Published var commits: [CommitInfo] = []
    @Published var currentVersion: Int = 0
    @Published var currentBranch: String = "main"

    // Settings
    @Published var configPath: String {
        didSet {
            SettingsStorage.shared.configPath = configPath
        }
    }

    private var gitManager: GitManager

    var fileName: String {
        (configPath as NSString).lastPathComponent
    }

    var repoPath: String {
        (configPath as NSString).deletingLastPathComponent
    }

    init() {
        let savedPath = SettingsStorage.shared.configPath
        self.configPath = savedPath
        self.gitManager = GitManager(repoPath: (savedPath as NSString).deletingLastPathComponent)

        loadFile()
        refreshGitInfo()
    }

    // MARK: - Settings

    func updateConfigPath(_ newPath: String) {
        configPath = newPath
        gitManager = GitManager(repoPath: (newPath as NSString).deletingLastPathComponent)
        loadFile()
        refreshGitInfo()
    }

    // MARK: - File Operations

    func loadFile() {
        do {
            let loadedContent = try String(contentsOfFile: configPath, encoding: .utf8)
            content = loadedContent
            originalContent = loadedContent
            hasUnsavedChanges = false
            statusMessage = "Loaded"
        } catch {
            content = ""
            originalContent = ""
            statusMessage = "Error: \(error.localizedDescription)"
        }
    }

    func save() {
        do {
            try content.write(toFile: configPath, atomically: true, encoding: .utf8)
            originalContent = content
            hasUnsavedChanges = false
            statusMessage = "Saved"
        } catch {
            statusMessage = "Error: \(error.localizedDescription)"
        }
    }

    func updateContent(_ newContent: String) {
        content = newContent
        hasUnsavedChanges = content != originalContent
    }

    // MARK: - Git Operations

    func refreshGitInfo() {
        Task {
            await loadCommits()
            await loadBranch()
        }
    }

    private func loadCommits() async {
        do {
            let commitList = try await gitManager.getRecentCommits()
            await MainActor.run {
                commits = commitList
                currentVersion = commitList.first?.version ?? 0
            }
        } catch {
            // Ignore errors
        }
    }

    private func loadBranch() async {
        do {
            let branch = try await gitManager.getCurrentBranch()
            await MainActor.run {
                currentBranch = branch
            }
        } catch {
            // Ignore errors
        }
    }

    func commitAndPush() {
        isLoading = true
        statusMessage = "Pushing..."

        Task {
            do {
                // Save first
                try content.write(toFile: configPath, atomically: true, encoding: .utf8)
                await MainActor.run {
                    originalContent = content
                    hasUnsavedChanges = false
                }

                // Get next version and commit
                let version = try await gitManager.getNextVersion()
                let message = "Update config v\(version)"
                try await gitManager.commitAndPush(message: message)

                await MainActor.run {
                    currentVersion = version
                    statusMessage = "Pushed v\(version)"
                    isLoading = false
                }

                await loadCommits()
            } catch {
                await MainActor.run {
                    statusMessage = "Error: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }
    }

    func revertToCommit(_ commit: CommitInfo) {
        isLoading = true
        statusMessage = "Reverting to v\(commit.version)..."

        Task {
            do {
                try await gitManager.revertToCommit(hash: commit.hash)

                await MainActor.run {
                    viewingCommit = nil  // Exit preview mode
                    loadFile()
                    statusMessage = "Reverted to v\(commit.version)"
                    isLoading = false
                }

                await loadCommits()
            } catch {
                await MainActor.run {
                    statusMessage = "Error: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }
    }

    // MARK: - Preview Historical Version

    func previewCommit(_ commit: CommitInfo) {
        // If clicking the current version, exit preview
        if commit.isHead {
            exitPreview()
            return
        }

        isLoading = true
        statusMessage = "Loading v\(commit.version)..."

        Task {
            do {
                let historicalContent = try await gitManager.getFileContent(at: commit.hash)

                await MainActor.run {
                    content = historicalContent
                    viewingCommit = commit
                    hasUnsavedChanges = false  // Not editable in preview mode
                    statusMessage = "Viewing v\(commit.version)"
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    statusMessage = "Error: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }
    }

    func exitPreview() {
        viewingCommit = nil
        loadFile()  // Reload current file
        statusMessage = "Back to current"
    }
}
