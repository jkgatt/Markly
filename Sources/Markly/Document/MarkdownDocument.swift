import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static var markdown: UTType {
        UTType(importedAs: "net.daringfireball.markdown", conformingTo: .plainText)
    }
}

enum SampleDocument {
    static let welcome: String = """
    # Welcome to Markly

    A fast, native macOS Markdown viewer.

    ## Features

    - Live preview with debounced render
    - Native NSTextView source pane with syntax highlight
    - Themes: light, dark, sepia, solarized, nord
    - Math via KaTeX: $E = mc^2$
    - Mermaid diagrams
    - Outline sidebar with scroll-sync

    ## Math

    Block math:

    $$
    \\int_0^\\infty x^2 e^{-x}\\,dx = 2
    $$

    ## Code

    ```swift
    func greet(_ name: String) -> String {
        "Hello, \\(name)!"
    }
    ```

    ## Diagram

    ```mermaid
    graph LR
    A[Editor] -->|debounce 160ms| B(WKWebView)
    B --> C{Render}
    C -->|markdown-it| D[HTML]
    C -->|KaTeX| E[Math]
    C -->|mermaid| F[Diagrams]
    ```

    ## Table

    | Engine | Speed | Notes |
    |--------|-------|-------|
    | markdown-it | fast | CommonMark + GFM |
    | KaTeX | very fast | offline-safe |
    | mermaid | ok | lazy-init |

    ## Tasks

    - [x] Multi-window via DocumentGroup
    - [x] Bi-directional scroll sync
    - [x] Premium typography
    - [ ] PDF export

    > Open any `.md` file with **⌘O** to begin.
    """
}

final class MarkdownDocument: ReferenceFileDocument {
    typealias Snapshot = String

    static var readableContentTypes: [UTType] { [.markdown, .plainText] }
    static var writableContentTypes: [UTType] { [.markdown, .plainText] }

    @Published var text: String

    init(text: String = SampleDocument.welcome) {
        self.text = text
    }

    required init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let str = String(data: data, encoding: .utf8) {
            self.text = str
        } else {
            self.text = ""
        }
    }

    func snapshot(contentType: UTType) throws -> String { text }

    func fileWrapper(snapshot: String, configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(snapshot.utf8))
    }
}
