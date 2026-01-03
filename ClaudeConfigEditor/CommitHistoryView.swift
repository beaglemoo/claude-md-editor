import SwiftUI

struct CommitHistoryView: View {
    @Binding var isExpanded: Bool
    let commits: [CommitInfo]
    let selectedCommit: CommitInfo?
    let onSelect: (CommitInfo) -> Void
    let onRevert: (CommitInfo) -> Void

    @State private var confirmingRevert: CommitInfo?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() } }) {
                HStack {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 16)

                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 11))
                        .foregroundColor(.accentColor)

                    Text("Version History")
                        .font(.system(size: 11, weight: .medium))

                    Spacer()

                    Text("\(commits.count) versions")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.15))
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color(NSColor.controlBackgroundColor))

            if isExpanded {
                Divider()

                if commits.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 24))
                            .foregroundColor(.secondary)
                        Text("No commits yet")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(height: 80)
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(commits) { commit in
                                CommitRow(
                                    commit: commit,
                                    isSelected: selectedCommit?.hash == commit.hash,
                                    onSelect: { onSelect(commit) },
                                    onRevert: {
                                        confirmingRevert = commit
                                    }
                                )
                                if commit.id != commits.last?.id {
                                    Divider()
                                        .padding(.leading, 40)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .frame(maxHeight: 180)
                }
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .alert("Revert to this version?", isPresented: .init(
            get: { confirmingRevert != nil },
            set: { if !$0 { confirmingRevert = nil } }
        )) {
            Button("Cancel", role: .cancel) {
                confirmingRevert = nil
            }
            Button("Revert", role: .destructive) {
                if let commit = confirmingRevert {
                    onRevert(commit)
                }
                confirmingRevert = nil
            }
        } message: {
            if let commit = confirmingRevert {
                Text("This will restore CLAUDE.md to version \(commit.version). You can commit the change to save it.")
            }
        }
    }
}

struct CommitRow: View {
    let commit: CommitInfo
    let isSelected: Bool
    let onSelect: () -> Void
    let onRevert: () -> Void

    @State private var isHovered = false

    private var rowBackground: Color {
        if isSelected {
            return Color.accentColor.opacity(0.15)
        } else if isHovered {
            return Color.secondary.opacity(0.05)
        }
        return Color.clear
    }

    var body: some View {
        HStack(spacing: 12) {
            // Version indicator with timeline
            VStack(spacing: 0) {
                Circle()
                    .fill(commit.isHead ? Color.accentColor : (isSelected ? Color.purple : Color.secondary.opacity(0.4)))
                    .frame(width: 10, height: 10)
                    .overlay(
                        Circle()
                            .stroke(commit.isHead ? Color.accentColor : (isSelected ? Color.purple : Color.clear), lineWidth: 2)
                            .frame(width: 16, height: 16)
                    )
            }
            .frame(width: 20)

            // Version badge
            Text("v\(commit.version)")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(commit.isHead ? .white : (isSelected ? .white : .secondary))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(commit.isHead ? Color.accentColor : (isSelected ? Color.purple : Color.secondary.opacity(0.15)))
                .clipShape(RoundedRectangle(cornerRadius: 4))

            // Commit message
            VStack(alignment: .leading, spacing: 2) {
                Text(commit.message)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Text(commit.relativeDate)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Status badge
            if isSelected && !commit.isHead {
                Text("viewing")
                    .font(.system(size: 10))
                    .foregroundColor(.purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }

            // Revert button (hidden for current commit)
            if !commit.isHead {
                Button(action: onRevert) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 10))
                        Text("Revert")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(isHovered ? 0.15 : 0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(.plain)
                .opacity(isHovered ? 1 : 0.7)
            } else {
                Text("current")
                    .font(.system(size: 10))
                    .foregroundColor(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(rowBackground)
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#Preview {
    CommitHistoryView(
        isExpanded: .constant(true),
        commits: [
            CommitInfo(hash: "abc123", message: "Update config v3", relativeDate: "2 hours ago", version: 3, isHead: true),
            CommitInfo(hash: "def456", message: "Update config v2", relativeDate: "yesterday", version: 2, isHead: false),
            CommitInfo(hash: "ghi789", message: "Initial commit", relativeDate: "3 days ago", version: 1, isHead: false)
        ],
        selectedCommit: nil,
        onSelect: { _ in },
        onRevert: { _ in }
    )
    .frame(width: 500)
}
