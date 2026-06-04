import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var vm: DocumentViewModel
    @EnvironmentObject var theme: ThemeManager
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        ZStack {
            VibrancyBackground(material: theme.current.vibrancy, blendingMode: .behindWindow)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HSplitView {
                    if settings.showOutline {
                        OutlineView(
                            headings: vm.headings,
                            active: vm.activeHeadingID,
                            onSelect: { id in vm.jumpToHeading(id) }
                        )
                        .frame(minWidth: 200, idealWidth: 232, maxWidth: 340)
                        .background(.clear)
                    }
                    if settings.showEditor {
                        EditorView(
                            text: Binding(
                                get: { vm.text },
                                set: { vm.text = $0 }
                            ),
                            scrollToLine: $vm.sourceLineFromPreview,
                            onTopLineChanged: { line in vm.sourceLineFromEditor = line }
                        )
                        .frame(minWidth: 320)
                        .background(EditorBackground())
                    }
                    if settings.showPreview {
                        PreviewView(
                            text: vm.debouncedText,
                            theme: theme.current,
                            scrollTarget: vm.scrollTarget,
                            scrollToLine: vm.sourceLineFromEditor,
                            onActiveHeading: { id in vm.activeHeadingID = id },
                            onTopSourceLine: { line in vm.sourceLineFromPreview = line }
                        )
                        .frame(minWidth: 320)
                        .background(PreviewBackground(theme: theme.current))
                    }
                }
                StatusBarView(stats: vm.stats)
            }
        }
        .onDrop(of: [UTType.fileURL], isTargeted: nil) { providers in
            Self.handleDrop(providers)
        }
        .toolbar { toolbarContent }
        .onReceive(NotificationCenter.default.publisher(for: .markly_toggleOutline)) { _ in
            settings.showOutline.toggle()
        }
        .onReceive(NotificationCenter.default.publisher(for: .markly_toggleEditor)) { _ in
            settings.showEditor.toggle()
        }
        .onReceive(NotificationCenter.default.publisher(for: .markly_togglePreview)) { _ in
            settings.showPreview.toggle()
        }
    }

    private static let markdownExts: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn", "txt"]

    static func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers where provider.canLoadObject(ofClass: URL.self) {
            handled = true
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url, url.isFileURL else { return }
                let ext = url.pathExtension.lowercased()
                guard markdownExts.contains(ext) else { return }
                DispatchQueue.main.async {
                    NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, _ in }
                }
            }
        }
        return handled
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            PaneToggle(systemImage: "sidebar.leading", help: "Outline", pane: .outline, settings: settings)
            PaneToggle(systemImage: "square.split.2x1", help: "Editor", pane: .editor, settings: settings)
            PaneToggle(systemImage: "doc.richtext", help: "Preview", pane: .preview, settings: settings)
        }
        ToolbarItem(placement: .primaryAction) {
            ThemeSwatchPicker()
        }
    }
}

struct StatusBarView: View {
    let stats: DocumentStats

    var body: some View {
        HStack(spacing: 14) {
            Spacer()
            Text("\(stats.words) words")
            Text("\(stats.characters) chars")
            Text("\(stats.readingMinutes) min read")
        }
        .font(.system(size: 11, weight: .regular).monospacedDigit())
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .background(
            Rectangle()
                .fill(Color(nsColor: .textBackgroundColor).opacity(0.35))
                .overlay(
                    Rectangle()
                        .frame(height: 0.5)
                        .foregroundColor(Color.primary.opacity(0.08)),
                    alignment: .top
                )
        )
    }
}

struct PaneToggle: View {
    let systemImage: String
    let help: String
    let pane: Pane
    @ObservedObject var settings: AppSettings
    @State private var hovering = false

    private var isOn: Bool { settings.isVisible(pane) }
    private var locked: Bool { isOn && !settings.canHide(pane) }

    var body: some View {
        Button {
            settings.toggle(pane)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(foreground)
                .frame(width: 28, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(hovering && !locked ? Color.primary.opacity(0.06) : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(locked ? "\(help) — at least one pane must stay open" : help)
        .onHover { hovering = $0 }
        .opacity(locked ? 0.65 : 1.0)
    }

    private var foreground: AnyShapeStyle {
        if isOn { return AnyShapeStyle(Color.accentColor) }
        return AnyShapeStyle(.secondary)
    }
}

struct ThemeSwatchPicker: View {
    @EnvironmentObject var theme: ThemeManager
    @State private var hovering = false

    var body: some View {
        Menu {
            ForEach(Theme.allCases) { t in
                Button {
                    theme.current = t
                    theme.persist()
                } label: {
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(t.swatchBackground)
                            Circle()
                                .strokeBorder(t.swatchStroke, lineWidth: 0.5)
                            Circle()
                                .fill(t.swatchAccent)
                                .frame(width: 6, height: 6)
                                .offset(x: 2.5, y: 2.5)
                        }
                        .frame(width: 13, height: 13)
                        Text(t.displayName)
                        if theme.current == t {
                            Spacer(minLength: 8)
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(theme.current.swatchBackground)
                Circle()
                    .strokeBorder(theme.current.swatchStroke, lineWidth: 0.6)
                Circle()
                    .fill(theme.current.swatchAccent)
                    .frame(width: 7, height: 7)
                    .offset(x: 3, y: 3)
            }
            .frame(width: 16, height: 16)
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hovering ? Color.primary.opacity(0.06) : Color.clear)
            )
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .fixedSize()
        .onHover { hovering = $0 }
        .help("Theme — \(theme.current.displayName)")
    }
}

struct VibrancyBackground: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .followsWindowActiveState
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

struct EditorBackground: View {
    var body: some View {
        Rectangle()
            .fill(Color(nsColor: .textBackgroundColor).opacity(0.55))
            .overlay(
                Rectangle()
                    .frame(width: 0.5)
                    .foregroundColor(Color.primary.opacity(0.06)),
                alignment: .leading
            )
            .overlay(
                Rectangle()
                    .frame(width: 0.5)
                    .foregroundColor(Color.primary.opacity(0.06)),
                alignment: .trailing
            )
    }
}

struct PreviewBackground: View {
    let theme: Theme

    var body: some View {
        Rectangle()
            .fill(theme.previewSurface)
    }
}
