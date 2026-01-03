import SwiftUI

struct SettingsView: View {
    @Binding var isPresented: Bool
    @Binding var configPath: String
    let onSave: (String) -> Void

    @State private var editedPath: String = ""
    @State private var showFilePicker = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "gearshape.fill")
                    .foregroundColor(.accentColor)
                Text("Settings")
                    .font(.headline)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Content
            VStack(alignment: .leading, spacing: 16) {
                Text("CLAUDE.md Location")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)

                HStack {
                    TextField("Path to CLAUDE.md", text: $editedPath)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 13, design: .monospaced))

                    Button("Browse...") {
                        showFilePicker = true
                    }
                }

                Text("The file must be inside a Git repository for version control to work.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Divider()

                // Quick paths
                Text("Quick Select")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)

                QuickPathButton(label: "~/.claude/CLAUDE.md", icon: "house") {
                    let home = FileManager.default.homeDirectoryForCurrentUser.path
                    editedPath = "\(home)/.claude/CLAUDE.md"
                }
            }
            .padding()

            Divider()

            // Actions
            HStack {
                Button("Reset to Default") {
                    let home = FileManager.default.homeDirectoryForCurrentUser.path
                    editedPath = "\(home)/.claude/CLAUDE.md"
                }
                .foregroundColor(.secondary)

                Spacer()

                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    onSave(editedPath)
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            editedPath = configPath
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.plainText],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                editedPath = url.path
            }
        }
    }
}

struct QuickPathButton: View {
    let label: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                Text(label)
                    .font(.system(size: 11))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Settings Storage

class SettingsStorage {
    static let shared = SettingsStorage()

    private let key = "claudeConfigPath"
    private let defaults = UserDefaults.standard

    var configPath: String {
        get {
            if let path = defaults.string(forKey: key), !path.isEmpty {
                return path
            }
            return defaultPath
        }
        set {
            defaults.set(newValue, forKey: key)
        }
    }

    var defaultPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/.claude/CLAUDE.md"
    }
}

#Preview {
    SettingsView(
        isPresented: .constant(true),
        configPath: .constant("~/.claude/CLAUDE.md"),
        onSave: { _ in }
    )
}
