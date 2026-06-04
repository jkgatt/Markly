import Foundation
import Combine

@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private enum Key {
        static let showOutline = "markly.showOutline"
        static let showEditor = "markly.showEditor"
        static let showPreview = "markly.showPreview"
    }

    @Published var showOutline: Bool {
        didSet { UserDefaults.standard.set(showOutline, forKey: Key.showOutline) }
    }
    @Published var showEditor: Bool {
        didSet { UserDefaults.standard.set(showEditor, forKey: Key.showEditor) }
    }
    @Published var showPreview: Bool {
        didSet { UserDefaults.standard.set(showPreview, forKey: Key.showPreview) }
    }

    private init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            Key.showOutline: true,
            Key.showEditor: true,
            Key.showPreview: true
        ])
        showOutline = d.bool(forKey: Key.showOutline)
        showEditor = d.bool(forKey: Key.showEditor)
        showPreview = d.bool(forKey: Key.showPreview)
        ensureAtLeastOne()
    }

    func canHide(_ pane: Pane) -> Bool {
        visibleCount(excluding: pane) >= 1
    }

    func setVisible(_ pane: Pane, _ visible: Bool) {
        if !visible && !canHide(pane) { return }
        switch pane {
        case .outline: showOutline = visible
        case .editor: showEditor = visible
        case .preview: showPreview = visible
        }
    }

    func toggle(_ pane: Pane) {
        let current = isVisible(pane)
        setVisible(pane, !current)
    }

    func isVisible(_ pane: Pane) -> Bool {
        switch pane {
        case .outline: return showOutline
        case .editor: return showEditor
        case .preview: return showPreview
        }
    }

    private func visibleCount(excluding pane: Pane) -> Int {
        Pane.allCases.filter { $0 != pane && isVisible($0) }.count
    }

    private func ensureAtLeastOne() {
        if !showOutline && !showEditor && !showPreview {
            showPreview = true
        }
    }
}

enum Pane: String, CaseIterable {
    case outline, editor, preview
}
