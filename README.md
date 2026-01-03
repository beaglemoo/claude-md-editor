# Claude Config Editor

A native macOS app for editing your Claude Code `CLAUDE.md` configuration file with Git version control.

![Claude Config Editor](https://img.shields.io/badge/macOS-13.0+-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange) ![License](https://img.shields.io/badge/License-MIT-green)

## Features

- **Markdown Editor** - Edit your CLAUDE.md with syntax highlighting
  - Headers (blue), code blocks (green), bold (orange), lists (teal), links (indigo)
- **Line Numbers** - Toggle on/off
- **Version History** - See all commits with timestamps, click to preview any version
- **One-Click Push** - Save, commit, and push with auto-versioned messages (`Update config v1`, `v2`, etc.)
- **Revert** - Restore any previous version instantly (preview first, then revert)
- **Custom Path** - Point to any CLAUDE.md location

## Screenshots

```
┌──────────────────────────────────────────────────┐
│ [Save] [Commit & Push]        ● Ready  v3 │ main │
├──────────────────────────────────────────────────┤
│  1 │ # Global Instructions                       │
│  2 │ ## Branching Strategy                       │
│  3 │ Always create a new branch...              │
├──────────────────────────────────────────────────┤
│ ▼ Version History                                │
│   ● v3  Update config v3      2 hours ago        │
│   ○ v2  Update config v2      yesterday    [↩]   │
└──────────────────────────────────────────────────┘
```

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode 15+ or Swift 5.9+
- Git installed at `/usr/bin/git`

## Building from Source

### Option 1: Using the build script (Recommended)

```bash
# Clone the repository
git clone https://github.com/beaglemoo/Claude-Code.git
cd Claude-Code/ClaudeConfigEditor

# Build the app
./build-app.sh

# Run it
open ClaudeConfigEditor.app

# Or install to Applications
cp -r ClaudeConfigEditor.app /Applications/
```

### Option 2: Using Swift directly

```bash
# Debug build
swift build

# Run debug build
.build/debug/ClaudeConfigEditor

# Release build
swift build -c release
.build/release/ClaudeConfigEditor
```

### Option 3: Using Xcode

1. Open `Package.swift` in Xcode
2. Select the `ClaudeConfigEditor` scheme
3. Press `⌘R` to build and run
4. To export: Product → Archive → Distribute App

## Configuration

### Setting a Custom CLAUDE.md Path

On first launch, the app looks for `~/.claude/CLAUDE.md`. To use a different location:

1. Open the app
2. Click **Settings** (⚙️) in the toolbar or press `⌘,`
3. Enter your custom path (e.g., `/path/to/your/project/CLAUDE.md`)
4. Click **Save**

The path is saved to `~/Library/Preferences/com.claude.config-editor.plist`.

### Git Repository Setup

The app expects the CLAUDE.md file to be in a Git repository. Follow these steps to set up version control for your Claude configuration.

#### Step 1: Create a Private Repository on GitHub

1. Go to [github.com/new](https://github.com/new)
2. Name it something like `claude-config` or `claude-code-config`
3. **Important:** Select **Private** (your config may contain personal preferences)
4. Don't initialize with README (we'll push existing files)
5. Click **Create repository**

#### Step 2: Initialize Git in ~/.claude

```bash
# Navigate to your Claude config directory
cd ~/.claude

# Initialize git
git init

# Create .gitignore to exclude sensitive/unnecessary files
cat > .gitignore << 'EOF'
# Claude local files
statsig/
settings.json
projects.json
todos/
*.log

# Credentials (never commit these)
credentials*
*.key
*.pem

# OS files
.DS_Store
EOF

# Add your CLAUDE.md
git add CLAUDE.md .gitignore

# Initial commit
git commit -m "Initial commit: Claude Code configuration"
```

#### Step 3: Connect to GitHub and Push

```bash
# Add your private repository as remote
git remote add origin git@github.com:YOUR_USERNAME/claude-config.git

# Push to GitHub
git push -u origin main
```

#### What to Exclude

The `~/.claude` directory contains several files. Here's what each does:

| File/Folder | Include? | Description |
|-------------|----------|-------------|
| `CLAUDE.md` | ✅ Yes | Your global instructions - this is what the app edits |
| `.gitignore` | ✅ Yes | Git ignore rules |
| `settings.json` | ❌ No | Local app settings (auto-generated) |
| `projects.json` | ❌ No | Project-specific overrides |
| `statsig/` | ❌ No | Analytics/feature flags cache |
| `todos/` | ❌ No | Local todo storage |

> **Tip:** Only commit `CLAUDE.md` and `.gitignore`. Everything else is machine-specific or auto-generated.

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `⌘S` | Save file |
| `⌘,` | Open Settings |
| `⌘R` | Reload file |

## Project Structure

```
ClaudeConfigEditor/
├── Package.swift                 # Swift Package Manager config
├── build-app.sh                  # Build script for .app bundle
├── README.md                     # This file
└── ClaudeConfigEditor/
    ├── ClaudeConfigEditorApp.swift   # App entry point & state
    ├── ContentView.swift              # Main UI layout
    ├── MarkdownTextView.swift         # Editor with highlighting
    ├── GitManager.swift               # Git operations
    ├── CommitHistoryView.swift        # Version history panel
    └── SettingsView.swift             # Settings sheet
```

## Troubleshooting

### "Error loading file"
- Check that the path to CLAUDE.md is correct in Settings
- Ensure the file exists and is readable

### "Error: not a git repository"
- Initialize git in the directory containing CLAUDE.md
- See [Git Repository Setup](#git-repository-setup)

### "Error: failed to push"
- Check your git remote is configured correctly
- Ensure you have push access to the repository
- Try `git push` manually to see detailed errors

### App won't open (macOS Gatekeeper)
Since this is an unsigned app, you may need to:
1. Right-click the app → Open
2. Or: System Settings → Privacy & Security → Open Anyway

## License

MIT License - feel free to modify and distribute.

## Contributing

Pull requests welcome! Please ensure:
- Code builds without warnings
- Test on macOS 13+
- Update README if adding features
