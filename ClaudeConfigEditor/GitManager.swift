import Foundation

actor GitManager {
    private let repoPath: String
    private let filePath: String

    init(repoPath: String) {
        self.repoPath = repoPath
        self.filePath = "\(repoPath)/CLAUDE.md"
    }

    // MARK: - Commits

    func getRecentCommits(limit: Int = 20) async throws -> [CommitInfo] {
        let output = try await runGitCommand([
            "log", "--oneline", "--format=%H|%s|%ar", "-\(limit)", "--", "CLAUDE.md"
        ])

        let lines = output.components(separatedBy: "\n").filter { !$0.isEmpty }
        let headHash = try await getHeadHash()

        return lines.enumerated().compactMap { index, line in
            let parts = line.components(separatedBy: "|")
            guard parts.count >= 3 else { return nil }

            let hash = parts[0]
            let message = parts[1]
            let relativeDate = parts[2]

            // Extract version from message
            let version = extractVersion(from: message) ?? (lines.count - index)

            return CommitInfo(
                hash: hash,
                message: message,
                relativeDate: relativeDate,
                version: version,
                isHead: hash == headHash
            )
        }
    }

    func getCurrentVersion() async throws -> Int {
        let commits = try await getRecentCommits(limit: 50)
        return commits.first?.version ?? 0
    }

    func getNextVersion() async throws -> Int {
        let current = try await getCurrentVersion()
        return current + 1
    }

    private func getHeadHash() async throws -> String {
        let output = try await runGitCommand(["rev-parse", "HEAD"])
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func extractVersion(from message: String) -> Int? {
        let pattern = #"v(\d+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: message, range: NSRange(message.startIndex..., in: message)),
              let range = Range(match.range(at: 1), in: message) else {
            return nil
        }
        return Int(message[range])
    }

    // MARK: - Git Operations

    func commitAndPush(message: String) async throws {
        _ = try await runGitCommand(["add", "CLAUDE.md"])
        _ = try await runGitCommand(["commit", "-m", message])
        _ = try await runGitCommand(["push"])
    }

    func revertToCommit(hash: String) async throws {
        // Checkout the specific version of CLAUDE.md from that commit
        _ = try await runGitCommand(["checkout", hash, "--", "CLAUDE.md"])
    }

    func getFileContent(at hash: String) async throws -> String {
        // Get the content of CLAUDE.md at a specific commit
        let output = try await runGitCommand(["show", "\(hash):CLAUDE.md"])
        return output
    }

    func getCurrentBranch() async throws -> String {
        let output = try await runGitCommand(["branch", "--show-current"])
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Private

    private func runGitCommand(_ arguments: [String]) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            process.arguments = arguments
            process.currentDirectoryURL = URL(fileURLWithPath: repoPath)

            let pipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = pipe
            process.standardError = errorPipe

            do {
                try process.run()
                process.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                if process.terminationStatus == 0 {
                    continuation.resume(returning: output)
                } else {
                    let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                    let errorOutput = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    continuation.resume(throwing: GitError.commandFailed(errorOutput))
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

// MARK: - Models

struct CommitInfo: Identifiable {
    let id = UUID()
    let hash: String
    let message: String
    let relativeDate: String
    let version: Int
    let isHead: Bool
}

enum GitError: LocalizedError {
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let message):
            return message.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}
