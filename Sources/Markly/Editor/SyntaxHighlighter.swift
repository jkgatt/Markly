import AppKit

enum SyntaxHighlighter {
    private struct Rule {
        let pattern: String
        let attributes: [NSAttributedString.Key: Any]
        let options: NSRegularExpression.Options
    }

    private static let rules: [Rule] = buildRules()

    static func highlight(textView: NSTextView) {
        guard let storage = textView.textStorage else { return }
        let full = NSRange(location: 0, length: (storage.string as NSString).length)
        storage.beginEditing()
        let base: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.textColor,
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        ]
        storage.setAttributes(base, range: full)
        let text = storage.string
        let ns = text as NSString
        for rule in rules {
            guard let regex = try? NSRegularExpression(pattern: rule.pattern, options: rule.options) else { continue }
            regex.enumerateMatches(in: text, options: [], range: NSRange(location: 0, length: ns.length)) { match, _, _ in
                guard let r = match?.range else { return }
                storage.addAttributes(rule.attributes, range: r)
            }
        }
        storage.endEditing()
    }

    private static func buildRules() -> [Rule] {
        let mono = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        let monoBold = NSFont.monospacedSystemFont(ofSize: 13, weight: .bold)
        let h1 = NSFont.monospacedSystemFont(ofSize: 18, weight: .bold)
        let h2 = NSFont.monospacedSystemFont(ofSize: 16, weight: .bold)
        let h3 = NSFont.monospacedSystemFont(ofSize: 14, weight: .bold)

        let accent = NSColor.systemBlue
        let muted = NSColor.secondaryLabelColor
        let red = NSColor.systemRed
        let green = NSColor.systemGreen
        let purple = NSColor.systemPurple
        let orange = NSColor.systemOrange

        return [
            Rule(pattern: "^# .*$", attributes: [.foregroundColor: accent, .font: h1], options: [.anchorsMatchLines]),
            Rule(pattern: "^## .*$", attributes: [.foregroundColor: accent, .font: h2], options: [.anchorsMatchLines]),
            Rule(pattern: "^###+ .*$", attributes: [.foregroundColor: accent, .font: h3], options: [.anchorsMatchLines]),
            Rule(pattern: "^>.*$", attributes: [.foregroundColor: muted], options: [.anchorsMatchLines]),
            Rule(pattern: "^(\\s*)([-*+]|\\d+\\.)\\s", attributes: [.foregroundColor: orange, .font: monoBold], options: [.anchorsMatchLines]),
            Rule(pattern: "\\*\\*[^*]+\\*\\*", attributes: [.font: monoBold], options: []),
            Rule(pattern: "(?<!\\*)\\*(?!\\*)[^*\\n]+\\*(?!\\*)", attributes: [.foregroundColor: NSColor.textColor.withAlphaComponent(0.95), .obliqueness: 0.15], options: []),
            Rule(pattern: "`[^`\\n]+`", attributes: [.foregroundColor: red, .font: mono], options: []),
            Rule(pattern: "^```.*$", attributes: [.foregroundColor: muted], options: [.anchorsMatchLines]),
            Rule(pattern: "\\[[^\\]]+\\]\\([^\\)]+\\)", attributes: [.foregroundColor: green], options: []),
            Rule(pattern: "!\\[[^\\]]*\\]\\([^\\)]+\\)", attributes: [.foregroundColor: purple], options: []),
            Rule(pattern: "^---+$", attributes: [.foregroundColor: muted], options: [.anchorsMatchLines]),
            Rule(pattern: "^\\|.*\\|$", attributes: [.foregroundColor: muted], options: [.anchorsMatchLines])
        ]
    }
}
