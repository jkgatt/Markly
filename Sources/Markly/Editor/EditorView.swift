import SwiftUI
import AppKit

struct EditorView: NSViewRepresentable {
    @Binding var text: String
    @Binding var scrollToLine: Int?
    var onTopLineChanged: (Int) -> Void

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = MarklyTextView.scrollableInstance()
        guard let tv = scroll.documentView as? MarklyTextView else { return scroll }
        tv.delegate = context.coordinator
        tv.string = text
        context.coordinator.textView = tv
        context.coordinator.scrollView = scroll
        SyntaxHighlighter.highlight(textView: tv)
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.boundsDidChange(_:)),
            name: NSView.boundsDidChangeNotification,
            object: scroll.contentView
        )
        scroll.contentView.postsBoundsChangedNotifications = true
        return scroll
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let tv = nsView.documentView as? MarklyTextView else { return }
        if tv.string != text {
            let selected = tv.selectedRange()
            tv.string = text
            let newLen = (text as NSString).length
            tv.setSelectedRange(NSRange(location: min(selected.location, newLen), length: 0))
            SyntaxHighlighter.highlight(textView: tv)
        }
        if let line = scrollToLine, line != context.coordinator.lastScrolledLine {
            context.coordinator.lastScrolledLine = line
            context.coordinator.scroll(to: line)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: EditorView
        weak var textView: MarklyTextView?
        weak var scrollView: NSScrollView?
        var lastScrolledLine: Int? = nil
        private var reportPending = false

        init(_ parent: EditorView) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            parent.text = tv.string
            if let mtv = tv as? MarklyTextView {
                SyntaxHighlighter.highlight(textView: mtv)
            }
        }

        @objc func boundsDidChange(_ note: Notification) {
            guard !reportPending else { return }
            reportPending = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) { [weak self] in
                guard let self else { return }
                self.reportPending = false
                self.reportTopLine()
            }
        }

        private func reportTopLine() {
            guard let tv = textView, let scroll = scrollView else { return }
            let visibleRect = scroll.contentView.documentVisibleRect
            guard let layout = tv.layoutManager, let container = tv.textContainer else { return }
            let containerOrigin = tv.textContainerOrigin
            let pointInContainer = NSPoint(
                x: 0,
                y: visibleRect.origin.y - containerOrigin.y
            )
            let glyphIdx = layout.glyphIndex(for: pointInContainer, in: container)
            let charIdx = layout.characterIndexForGlyph(at: glyphIdx)
            let line = lineNumber(forCharIndex: charIdx, in: tv.string)
            parent.onTopLineChanged(line)
        }

        func scroll(to line: Int) {
            guard let tv = textView, let scroll = scrollView else { return }
            let charIdx = characterIndex(forLine: line, in: tv.string)
            guard let layout = tv.layoutManager, let container = tv.textContainer else { return }
            let glyphRange = layout.glyphRange(forCharacterRange: NSRange(location: charIdx, length: 0), actualCharacterRange: nil)
            let rect = layout.boundingRect(forGlyphRange: glyphRange, in: container)
            let containerOrigin = tv.textContainerOrigin
            let targetY = rect.origin.y + containerOrigin.y - 24
            let clamped = max(0, min(targetY, scroll.documentView?.frame.height ?? 0 - scroll.contentView.bounds.height))
            scroll.contentView.scroll(to: NSPoint(x: 0, y: clamped))
            scroll.reflectScrolledClipView(scroll.contentView)
        }

        private func lineNumber(forCharIndex idx: Int, in text: String) -> Int {
            let ns = text as NSString
            let safe = min(max(0, idx), ns.length)
            var line = 0
            var i = 0
            while i < safe {
                if ns.character(at: i) == 0x000A { line += 1 }
                i += 1
            }
            return line
        }

        private func characterIndex(forLine line: Int, in text: String) -> Int {
            let ns = text as NSString
            var currentLine = 0
            var i = 0
            while i < ns.length, currentLine < line {
                if ns.character(at: i) == 0x000A { currentLine += 1 }
                i += 1
            }
            return i
        }
    }
}

final class MarklyTextView: NSTextView {
    static func scrollableInstance() -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        scroll.scrollerStyle = .overlay

        let contentSize = scroll.contentSize
        let storage = NSTextStorage()
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)
        let container = NSTextContainer(containerSize: NSSize(width: contentSize.width, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)

        let tv = MarklyTextView(frame: NSRect(origin: .zero, size: contentSize), textContainer: container)
        tv.minSize = NSSize(width: 0, height: contentSize.height)
        tv.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.allowsUndo = true
        tv.isRichText = false
        tv.importsGraphics = false
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = false
        tv.isAutomaticLinkDetectionEnabled = false
        tv.font = NSFont.monospacedSystemFont(ofSize: 13.5, weight: .regular)
        tv.textContainerInset = NSSize(width: 28, height: 28)
        tv.usesFindBar = true
        tv.isIncrementalSearchingEnabled = true
        tv.backgroundColor = .clear
        tv.drawsBackground = false
        tv.insertionPointColor = NSColor.controlAccentColor
        tv.defaultParagraphStyle = {
            let p = NSMutableParagraphStyle()
            p.lineSpacing = 3
            p.lineHeightMultiple = 1.05
            return p
        }()

        scroll.documentView = tv
        return scroll
    }

    override var acceptsFirstResponder: Bool { true }

    override func didChangeText() {
        super.didChangeText()
        // Apply default paragraph style to new text
        if let storage = self.textStorage, let p = self.defaultParagraphStyle {
            storage.addAttribute(.paragraphStyle, value: p, range: NSRange(location: 0, length: storage.length))
        }
    }
}
