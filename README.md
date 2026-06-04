# Markly

Fast, native macOS Markdown viewer and editor. Swift + SwiftUI + WKWebView.

## Download & install

**Prebuilt app** — grab the latest `Markly.zip` from [Releases](https://github.com/jkgatt/Markly/releases), unzip, drag `Markly.app` into `/Applications`.

> The build is ad-hoc signed (not notarized). On first launch macOS Gatekeeper blocks it — right-click `Markly.app` → **Open**, or run:
> ```sh
> xattr -dr com.apple.quarantine /Applications/Markly.app
> ```

**Homebrew**

```sh
brew install --cask jkgatt/tap/markly
```

**From source** — see [Build & install](#build--install) (requires Xcode command-line tools / Swift 5.9+).

## Features

- Live preview with ~160ms debounced re-render
- Native `NSTextView` source pane with syntax highlight
- Three-pane layout (outline / editor / preview), each toggleable
- **Bi-directional scroll sync** — editor ↔ preview track each other via `data-source-line` mapping
- **Multi-window** — `DocumentGroup` opens one window per file, undo/dirty state per window
- Themes: Light, Dark, Sepia, Solarized, Nord — switches NSAppearance per-window for true native dark mode
- Transparent titlebar + `NSVisualEffectView` vibrancy
- Outline sidebar with **active-heading highlight** that follows preview scroll
- KaTeX math (`$inline$` and `$$block$$`) — bundled woff2 fonts, fully offline
- Mermaid diagrams (` ```mermaid ` fences) — theme-aware
- GitHub-Flavored code highlight via `highlight.js` with language label tags
- Task lists (`- [ ]` / `- [x]`)
- **Export to PDF** (`⌘E`) and **self-contained HTML** (`⇧⌘E`) — styles inlined, opens anywhere
- **Drag-and-drop** any `.md` onto the window to open it
- **Find & Replace** (`⌘F` / `⌥⌘F`) via the native find bar
- **Live status bar** — word count, character count, reading-time estimate
- **Crash recovery** — debounced recovery snapshots restore unsaved edits on relaunch
- Document-based file handling — registers as a handler for `.md`, `.markdown`, `.mdown`, `.mkd`, `.mkdn`
- Save / Save As / Open / Recent docs via standard panels

## Build & install

Three entry points:

```sh
make install      # full production: build → /Applications/Markly.app → default .md handler
make dev          # fast iteration via swift run (no .app bundling)
make build        # build only → ./Markly.app (does not install)
```

Underlying scripts: `install.sh`, `dev.sh`, `build.sh`.

`make install` does:
1. `swift build -c release`
2. Assembles `./Markly.app` bundle (binary + Info.plist + resources + Markly.icns)
3. Ad-hoc codesigns
4. Quits any running instance
5. Copies to `/Applications/Markly.app` via `ditto` (preserves xattrs)
6. Strips quarantine attribute
7. Unregisters stale local builds + registers `/Applications/` copy
8. Sets Markly as default handler for `.md`/`.markdown`/`.mdown`/`.mkd`/`.mkdn` via `duti`

After install, launch via Spotlight (⌘Space → "Markly"), Dock, double-click any `.md`, or:

```sh
open -a Markly path/to/file.md
```

Bump version in `Info.plist` (`CFBundleShortVersionString`, `CFBundleVersion`) before each release. Check with `make version`.

To regenerate the icon after editing `Assets/draw-icon.swift`:

```sh
make icon
make install
```

To remove:

```sh
make uninstall
```

## Run

```sh
open ./Markly.app
open -a ./Markly.app path/to/file.md
```

Default shortcuts:

| Shortcut | Action |
|----------|--------|
| ⌘N | New |
| ⌘O | Open |
| ⌘S / ⇧⌘S | Save / Save As |
| ⌘E / ⇧⌘E | Export PDF / Export HTML |
| ⌘F / ⌥⌘F | Find / Find and Replace |
| ⌘G / ⇧⌘G | Find next / previous |
| ⌥⌘1 / ⌥⌘2 / ⌥⌘3 | Toggle outline / editor / preview |
| ⇧⌘L / ⇧⌘D | Light / Dark theme |
| ⇧⌘P / ⇧⌘K / ⇧⌘N | Sepia / Solarized / Nord theme |

## Stack

- SwiftUI shell, `NSViewRepresentable` wrappers for `NSTextView` (editor) and `WKWebView` (preview)
- Rendering inside the WebView:
  - `markdown-it` (CommonMark + GFM + linkify + typographer)
  - `markdown-it-task-lists`
  - `highlight.js` for fenced code
  - `KaTeX` for math (auto-extracted before markdown parsing so `$…$` survives)
  - `mermaid` for diagrams (post-render replace)
- Heading outline parsed in Swift (`HeadingParser`) — fenced code aware

## Layout

```
markdown-app/
├── Package.swift
├── Info.plist
├── build.sh
└── Sources/Markly/
    ├── MarklyApp.swift              # @main, menus, export/find commands, scenes
    ├── ContentView.swift            # HSplitView + toolbar + status bar + drop
    ├── Document/DocumentStore.swift # text, debounce, stats, recovery wiring
    ├── Document/RecoveryManager.swift # crash-recovery snapshots
    ├── Editor/
    │   ├── EditorView.swift         # NSTextView wrapper
    │   └── SyntaxHighlighter.swift  # regex-based MD coloring
    ├── Preview/PreviewView.swift    # WKWebView wrapper + JS bridge
    ├── Outline/
    │   ├── HeadingParser.swift      # # heading -> slug + level
    │   └── OutlineView.swift
    ├── Theme/Theme.swift
    └── Resources/
        ├── preview.html             # loaded into WKWebView
        ├── preview.js               # markdown-it + KaTeX + mermaid orchestration
        ├── themes/{light,dark,sepia,solarized,nord}.css
        └── lib/                     # vendored JS + KaTeX woff2 fonts
```

## Known limitations / next

- No frontmatter / TOC heading metadata
- No image paste → file insertion
- HTML export is not notarized-signed; PDF export uses the current preview theme

## Contributing

Issues and PRs welcome. Build with `make dev`, keep the no-comments / native-first style of the existing code.

## License

[MIT](LICENSE) © Jean Gatt
