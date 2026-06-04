import SwiftUI
import AppKit

@main
struct MarklyApp: App {
    @StateObject private var themeManager = ThemeManager()

    init() {
        WindowChrome.applyAppearanceDefaults()
    }

    var body: some Scene {
        DocumentGroup(newDocument: { MarkdownDocument() }) { file in
            DocumentRoot(document: file.document, fileURL: file.fileURL)
                .environmentObject(themeManager)
                .background(WindowAccessor { window in
                    WindowChrome.style(window, theme: themeManager.current)
                })
                .onChange(of: themeManager.current) { newTheme in
                    for w in NSApp.windows where w.contentView != nil {
                        WindowChrome.applyTheme(newTheme, to: w)
                    }
                }
                .frame(minWidth: 880, minHeight: 520)
        }
        .commands {
            CommandGroup(after: .importExport) {
                Button("Export as PDF…") {
                    NotificationCenter.default.post(name: .markly_export, object: nil, userInfo: ["format": "pdf"])
                }
                .keyboardShortcut("e", modifiers: [.command])
                Button("Export as HTML…") {
                    NotificationCenter.default.post(name: .markly_export, object: nil, userInfo: ["format": "html"])
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandGroup(after: .textEditing) {
                Divider()
                Button("Find…") {
                    TextFinderBridge.perform(.showFindInterface)
                }
                .keyboardShortcut("f", modifiers: [.command])
                Button("Find and Replace…") {
                    TextFinderBridge.perform(.showReplaceInterface)
                }
                .keyboardShortcut("f", modifiers: [.command, .option])
                Button("Find Next") {
                    TextFinderBridge.perform(.nextMatch)
                }
                .keyboardShortcut("g", modifiers: [.command])
                Button("Find Previous") {
                    TextFinderBridge.perform(.previousMatch)
                }
                .keyboardShortcut("g", modifiers: [.command, .shift])
            }
            CommandMenu("Theme") {
                ForEach(Theme.allCases) { theme in
                    Button(theme.displayName) {
                        themeManager.current = theme
                        themeManager.persist()
                    }
                    .keyboardShortcut(theme.shortcut, modifiers: [.command, .shift])
                }
            }
            CommandGroup(after: .toolbar) {
                Divider()
                Button("Toggle Outline") {
                    NotificationCenter.default.post(name: .markly_toggleOutline, object: nil)
                }
                .keyboardShortcut("1", modifiers: [.command, .option])
                Button("Toggle Editor") {
                    NotificationCenter.default.post(name: .markly_toggleEditor, object: nil)
                }
                .keyboardShortcut("2", modifiers: [.command, .option])
                Button("Toggle Preview") {
                    NotificationCenter.default.post(name: .markly_togglePreview, object: nil)
                }
                .keyboardShortcut("3", modifiers: [.command, .option])
            }
        }
    }
}

extension Notification.Name {
    static let markly_toggleOutline = Notification.Name("markly.toggleOutline")
    static let markly_toggleEditor = Notification.Name("markly.toggleEditor")
    static let markly_togglePreview = Notification.Name("markly.togglePreview")
    static let markly_export = Notification.Name("markly.export")
}

enum TextFinderBridge {
    static func perform(_ action: NSTextFinder.Action) {
        let item = NSMenuItem()
        item.tag = action.rawValue
        NSApp.sendAction(#selector(NSTextView.performTextFinderAction(_:)), to: nil, from: item)
    }
}

struct DocumentRoot: View {
    @ObservedObject var document: MarkdownDocument
    let fileURL: URL?
    @StateObject private var vm: DocumentViewModel

    init(document: MarkdownDocument, fileURL: URL?) {
        self.document = document
        self.fileURL = fileURL
        _vm = StateObject(wrappedValue: DocumentViewModel(document: document, fileURL: fileURL))
    }

    var body: some View {
        ContentView()
            .environmentObject(vm)
            .onChange(of: fileURL) { vm.updateFileURL($0) }
    }
}

struct WindowAccessor: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window { onWindow(window) }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = nsView.window { onWindow(window) }
        }
    }
}

enum WindowChrome {
    static func applyAppearanceDefaults() {
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    static func style(_ window: NSWindow, theme: Theme) {
        window.titlebarAppearsTransparent = false
        window.titleVisibility = .visible
        window.styleMask.remove(.fullSizeContentView)
        window.isMovableByWindowBackground = false
        window.toolbarStyle = .unified
        window.toolbar?.displayMode = .iconOnly
        applyTheme(theme, to: window)
    }

    static func applyTheme(_ theme: Theme, to window: NSWindow) {
        window.appearance = theme.nsAppearance
    }
}
