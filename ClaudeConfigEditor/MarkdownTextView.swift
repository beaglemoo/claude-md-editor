import SwiftUI
import AppKit

struct MarkdownTextView: View {
    @Binding var text: String
    var showLineNumbers: Bool = true
    var onTextChange: (String) -> Void

    var body: some View {
        HStack(spacing: 0) {
            if showLineNumbers {
                LineNumbersView(text: text)
            }

            MarkdownEditor(text: $text, onTextChange: onTextChange)
        }
    }
}

// MARK: - Line Numbers View

struct LineNumbersView: View {
    let text: String

    private var lineCount: Int {
        max(1, text.components(separatedBy: "\n").count)
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .trailing, spacing: 0) {
                ForEach(1...lineCount, id: \.self) { num in
                    Text("\(num)")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.secondary)
                        .frame(height: 18)
                }
            }
            .padding(.top, 8)
            .padding(.trailing, 8)
        }
        .frame(width: 45)
        .background(Color(NSColor.controlBackgroundColor))
        .overlay(
            Rectangle()
                .fill(Color(NSColor.separatorColor))
                .frame(width: 1),
            alignment: .trailing
        )
    }
}

// MARK: - Markdown Editor (NSTextView wrapper)

struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    var onTextChange: (String) -> Void

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = NSColor.textBackgroundColor

        let textView = MarkdownNSTextView()
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.isRichText = false
        textView.usesFontPanel = false
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.backgroundColor = NSColor.textBackgroundColor
        textView.textColor = NSColor.textColor
        textView.insertionPointColor = NSColor.textColor
        textView.autoresizingMask = [.width, .height]
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.delegate = context.coordinator

        textView.string = text
        textView.applyMarkdownHighlighting()

        scrollView.documentView = textView

        context.coordinator.textView = textView

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? MarkdownNSTextView else { return }

        if textView.string != text {
            let selectedRanges = textView.selectedRanges
            textView.string = text
            textView.applyMarkdownHighlighting()
            if !selectedRanges.isEmpty {
                textView.selectedRanges = selectedRanges
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditor
        weak var textView: MarkdownNSTextView?

        init(_ parent: MarkdownEditor) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? MarkdownNSTextView else { return }
            parent.onTextChange(textView.string)
            textView.applyMarkdownHighlighting()
        }
    }
}

// MARK: - Markdown NSTextView

class MarkdownNSTextView: NSTextView {
    private var isHighlighting = false

    func applyMarkdownHighlighting() {
        guard !isHighlighting, !string.isEmpty else { return }
        isHighlighting = true
        defer { isHighlighting = false }

        let fullRange = NSRange(location: 0, length: string.count)
        let content = string as NSString

        textStorage?.beginEditing()

        let defaultFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        textStorage?.setAttributes([
            .font: defaultFont,
            .foregroundColor: NSColor.textColor
        ], range: fullRange)

        // Headers - blue bold
        highlightPattern(#"^#{1,6}\s.*$"#, color: .systemBlue, font: NSFont.monospacedSystemFont(ofSize: 14, weight: .bold))

        // Code blocks - green
        highlightPattern(#"```[\s\S]*?```"#, color: .systemGreen, font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular))

        // Inline code - green
        highlightPattern(#"`[^`\n]+`"#, color: .systemGreen, font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular))

        // Bold - orange
        highlightPattern(#"\*\*[^*]+\*\*"#, color: .systemOrange, font: NSFont.monospacedSystemFont(ofSize: 13, weight: .bold))

        // Lists - teal
        highlightPattern(#"^[\s]*[-*+]\s"#, color: .systemTeal, font: defaultFont)
        highlightPattern(#"^\s*\d+\.\s"#, color: .systemTeal, font: defaultFont)

        // Links - indigo
        highlightPattern(#"\[([^\]]+)\]\([^)]+\)"#, color: .systemIndigo, font: defaultFont)

        textStorage?.endEditing()
    }

    private func highlightPattern(_ pattern: String, color: NSColor, font: NSFont) {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else { return }
        let content = string as NSString
        let fullRange = NSRange(location: 0, length: content.length)

        regex.enumerateMatches(in: string, options: [], range: fullRange) { match, _, _ in
            guard let matchRange = match?.range else { return }
            textStorage?.addAttributes([
                .foregroundColor: color,
                .font: font
            ], range: matchRange)
        }
    }
}
