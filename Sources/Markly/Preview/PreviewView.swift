import SwiftUI
@preconcurrency import WebKit

struct PreviewView: NSViewRepresentable {
    let text: String
    let theme: Theme
    let scrollTarget: String?
    let scrollToLine: Int?
    var onActiveHeading: (String?) -> Void
    var onTopSourceLine: (Int) -> Void

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "markly")
        config.userContentController = controller
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        if #available(macOS 11.0, *) {
            config.defaultWebpagePreferences.allowsContentJavaScript = true
        }

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsMagnification = true
        webView.underPageBackgroundColor = .clear

        context.coordinator.webView = webView
        context.coordinator.onActiveHeading = onActiveHeading
        context.coordinator.onTopSourceLine = onTopSourceLine
        context.coordinator.observeExport()

        let candidates = [
            Bundle.module.url(forResource: "preview", withExtension: "html"),
            Bundle.module.url(forResource: "Resources/preview", withExtension: "html")
        ]
        if let url = candidates.compactMap({ $0 }).first {
            let access = url.deletingLastPathComponent()
            webView.loadFileURL(url, allowingReadAccessTo: access)
        }
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {
        context.coordinator.onActiveHeading = onActiveHeading
        context.coordinator.onTopSourceLine = onTopSourceLine
        context.coordinator.queue(
            text: text,
            theme: theme,
            scrollTarget: scrollTarget,
            scrollToLine: scrollToLine
        )
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        weak var webView: WKWebView?
        var onActiveHeading: ((String?) -> Void)?
        var onTopSourceLine: ((Int) -> Void)?

        private var ready = false
        private var pendingText: String?
        private var pendingTheme: Theme?
        private var pendingScroll: String?
        private var pendingLine: Int?
        private var lastTheme: Theme?
        private var lastScroll: String?
        private var lastLine: Int?

        func queue(text: String, theme: Theme, scrollTarget: String?, scrollToLine: Int?) {
            pendingText = text
            pendingTheme = theme
            pendingScroll = scrollTarget
            pendingLine = scrollToLine
            flush()
        }

        private func flush() {
            guard ready, let webView else { return }
            if let theme = pendingTheme, theme != lastTheme {
                webView.evaluateJavaScript("window.Markly.setTheme('\(theme.jsKey)')")
                lastTheme = theme
                pendingTheme = nil
            }
            if let text = pendingText {
                let escaped = Self.jsString(text)
                webView.evaluateJavaScript("window.Markly.setText(\(escaped))")
                pendingText = nil
            }
            if let target = pendingScroll, target != lastScroll {
                webView.evaluateJavaScript("window.Markly.scrollTo('\(target)')")
                lastScroll = target
                pendingScroll = nil
            }
            if let line = pendingLine, line != lastLine {
                webView.evaluateJavaScript("window.Markly.scrollToLine(\(line))")
                lastLine = line
                pendingLine = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            ready = true
            flush()
        }

        func observeExport() {
            NotificationCenter.default.removeObserver(self, name: .markly_export, object: nil)
            NotificationCenter.default.addObserver(
                self, selector: #selector(handleExport(_:)),
                name: .markly_export, object: nil
            )
        }

        @objc private func handleExport(_ note: Notification) {
            guard let webView, webView.window?.isKeyWindow == true else { return }
            let format = (note.userInfo?["format"] as? String) ?? "pdf"
            if format == "html" { exportHTML(from: webView) } else { exportPDF(from: webView) }
        }

        private func suggestedName(_ ext: String) -> String {
            let title = webView?.window?.title ?? "Document"
            let base = (title as NSString).deletingPathExtension
            return (base.isEmpty ? "Document" : base) + "." + ext
        }

        private func exportPDF(from webView: WKWebView) {
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.pdf]
            panel.nameFieldStringValue = suggestedName("pdf")
            guard panel.runModal() == .OK, let url = panel.url else { return }
            let cfg = WKPDFConfiguration()
            webView.createPDF(configuration: cfg) { result in
                switch result {
                case .success(let data):
                    try? data.write(to: url)
                case .failure(let err):
                    NSApp.presentError(err)
                }
            }
        }

        private func exportHTML(from webView: WKWebView) {
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.html]
            panel.nameFieldStringValue = suggestedName("html")
            guard panel.runModal() == .OK, let url = panel.url else { return }
            webView.evaluateJavaScript("window.Markly.exportHTML()") { value, _ in
                guard let html = value as? String else { return }
                try? html.data(using: .utf8)?.write(to: url)
            }
        }

        deinit { NotificationCenter.default.removeObserver(self) }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "markly",
                  let dict = message.body as? [String: Any],
                  let type = dict["type"] as? String else { return }
            switch type {
            case "openURL":
                if let urlString = dict["url"] as? String, let url = URL(string: urlString) {
                    NSWorkspace.shared.open(url)
                }
            case "activeHeading":
                let id = dict["id"] as? String
                onActiveHeading?(id)
            case "topSourceLine":
                if let line = dict["line"] as? Int { onTopSourceLine?(line) }
            default: break
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else { decisionHandler(.allow); return }
            if url.scheme == "file" || navigationAction.navigationType == .other {
                decisionHandler(.allow)
                return
            }
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        }

        private static func jsString(_ str: String) -> String {
            var out = "\""
            for ch in str.unicodeScalars {
                switch ch {
                case "\\": out += "\\\\"
                case "\"": out += "\\\""
                case "\n": out += "\\n"
                case "\r": out += "\\r"
                case "\t": out += "\\t"
                case "\u{2028}": out += "\\u2028"
                case "\u{2029}": out += "\\u2029"
                default:
                    if ch.value < 0x20 {
                        out += String(format: "\\u%04x", ch.value)
                    } else {
                        out.unicodeScalars.append(ch)
                    }
                }
            }
            out += "\""
            return out
        }
    }
}
