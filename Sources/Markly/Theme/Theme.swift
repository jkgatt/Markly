import SwiftUI
import AppKit

enum Theme: String, CaseIterable, Identifiable {
    case light
    case dark
    case sepia
    case solarized
    case nord

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .sepia: return "Sepia"
        case .solarized: return "Solarized"
        case .nord: return "Nord"
        }
    }

    var shortcut: KeyEquivalent {
        switch self {
        case .light: return "l"
        case .dark: return "d"
        case .sepia: return "p"
        case .solarized: return "k"
        case .nord: return "n"
        }
    }

    var jsKey: String { rawValue }

    var isDark: Bool {
        switch self {
        case .dark, .solarized, .nord: return true
        case .light, .sepia: return false
        }
    }

    var vibrancy: NSVisualEffectView.Material {
        switch self {
        case .light: return .windowBackground
        case .dark: return .underWindowBackground
        case .sepia: return .windowBackground
        case .solarized: return .underWindowBackground
        case .nord: return .underWindowBackground
        }
    }

    var previewSurface: Color {
        switch self {
        case .light: return Color(red: 1.0, green: 1.0, blue: 1.0).opacity(0.65)
        case .dark: return Color(red: 0.05, green: 0.07, blue: 0.09).opacity(0.85)
        case .sepia: return Color(red: 0.96, green: 0.93, blue: 0.86).opacity(0.85)
        case .solarized: return Color(red: 0.0, green: 0.17, blue: 0.21).opacity(0.85)
        case .nord: return Color(red: 0.18, green: 0.20, blue: 0.25).opacity(0.85)
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .light, .sepia: return NSAppearance(named: .aqua)
        case .dark, .solarized, .nord: return NSAppearance(named: .darkAqua)
        }
    }

    var editorBackground: NSColor {
        switch self {
        case .light:
            return NSColor(calibratedRed: 1, green: 1, blue: 1, alpha: 0.55)
        case .dark:
            return NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.12, alpha: 0.72)
        case .sepia:
            return NSColor(calibratedRed: 0.97, green: 0.93, blue: 0.84, alpha: 0.75)
        case .solarized:
            return NSColor(calibratedRed: 0.0, green: 0.17, blue: 0.21, alpha: 0.85)
        case .nord:
            return NSColor(calibratedRed: 0.18, green: 0.20, blue: 0.25, alpha: 0.85)
        }
    }

    var swatchBackground: Color {
        switch self {
        case .light: return Color(red: 0.98, green: 0.98, blue: 0.99)
        case .dark: return Color(red: 0.10, green: 0.11, blue: 0.14)
        case .sepia: return Color(red: 0.96, green: 0.91, blue: 0.78)
        case .solarized: return Color(red: 0.00, green: 0.17, blue: 0.21)
        case .nord: return Color(red: 0.18, green: 0.20, blue: 0.25)
        }
    }

    var swatchAccent: Color {
        switch self {
        case .light: return Color(red: 0.18, green: 0.43, blue: 0.96)
        case .dark: return Color(red: 0.43, green: 0.63, blue: 1.00)
        case .sepia: return Color(red: 0.65, green: 0.36, blue: 0.09)
        case .solarized: return Color(red: 0.15, green: 0.55, blue: 0.82)
        case .nord: return Color(red: 0.53, green: 0.75, blue: 0.82)
        }
    }

    var swatchStroke: Color {
        switch self {
        case .light: return Color.black.opacity(0.18)
        case .dark, .solarized, .nord: return Color.white.opacity(0.22)
        case .sepia: return Color(red: 0.62, green: 0.50, blue: 0.30).opacity(0.6)
        }
    }

    var iconBackgroundTop: NSColor {
        switch self {
        case .light: return NSColor(srgbRed: 0.99, green: 0.99, blue: 1.00, alpha: 1)
        case .dark: return NSColor(srgbRed: 0.16, green: 0.18, blue: 0.22, alpha: 1)
        case .sepia: return NSColor(srgbRed: 0.98, green: 0.94, blue: 0.83, alpha: 1)
        case .solarized: return NSColor(srgbRed: 0.04, green: 0.23, blue: 0.27, alpha: 1)
        case .nord: return NSColor(srgbRed: 0.24, green: 0.27, blue: 0.34, alpha: 1)
        }
    }

    var iconBackgroundBottom: NSColor {
        switch self {
        case .light: return NSColor(srgbRed: 0.92, green: 0.93, blue: 0.96, alpha: 1)
        case .dark: return NSColor(srgbRed: 0.08, green: 0.09, blue: 0.12, alpha: 1)
        case .sepia: return NSColor(srgbRed: 0.90, green: 0.83, blue: 0.66, alpha: 1)
        case .solarized: return NSColor(srgbRed: 0.00, green: 0.13, blue: 0.17, alpha: 1)
        case .nord: return NSColor(srgbRed: 0.15, green: 0.17, blue: 0.21, alpha: 1)
        }
    }

    var iconAccent: NSColor {
        switch self {
        case .light: return NSColor(srgbRed: 0.18, green: 0.43, blue: 0.96, alpha: 1)
        case .dark: return NSColor(srgbRed: 0.43, green: 0.63, blue: 1.00, alpha: 1)
        case .sepia: return NSColor(srgbRed: 0.65, green: 0.36, blue: 0.09, alpha: 1)
        case .solarized: return NSColor(srgbRed: 0.15, green: 0.55, blue: 0.82, alpha: 1)
        case .nord: return NSColor(srgbRed: 0.53, green: 0.75, blue: 0.82, alpha: 1)
        }
    }

    var iconStroke: NSColor {
        switch self {
        case .light: return NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.10)
        case .dark, .solarized, .nord: return NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12)
        case .sepia: return NSColor(srgbRed: 0.55, green: 0.42, blue: 0.20, alpha: 0.35)
        }
    }

    var iconGlyph: NSColor {
        switch self {
        case .light: return NSColor(srgbRed: 0.12, green: 0.14, blue: 0.20, alpha: 1)
        case .dark: return NSColor(srgbRed: 0.95, green: 0.96, blue: 0.99, alpha: 1)
        case .sepia: return NSColor(srgbRed: 0.30, green: 0.20, blue: 0.10, alpha: 1)
        case .solarized: return NSColor(srgbRed: 0.99, green: 0.96, blue: 0.89, alpha: 1)
        case .nord: return NSColor(srgbRed: 0.93, green: 0.94, blue: 0.96, alpha: 1)
        }
    }

    var editorTextColor: NSColor {
        switch self {
        case .light: return NSColor(calibratedRed: 0.11, green: 0.13, blue: 0.16, alpha: 1)
        case .dark: return NSColor(calibratedRed: 0.87, green: 0.89, blue: 0.93, alpha: 1)
        case .sepia: return NSColor(calibratedRed: 0.23, green: 0.18, blue: 0.12, alpha: 1)
        case .solarized: return NSColor(calibratedRed: 0.83, green: 0.80, blue: 0.63, alpha: 1)
        case .nord: return NSColor(calibratedRed: 0.85, green: 0.87, blue: 0.91, alpha: 1)
        }
    }
}

@MainActor
final class ThemeManager: ObservableObject {
    @Published var current: Theme {
        didSet {
            IconRenderer.apply(current)
        }
    }

    init() {
        if let saved = UserDefaults.standard.string(forKey: "markly.theme"),
           let theme = Theme(rawValue: saved) {
            current = theme
        } else {
            let app = NSApp?.effectiveAppearance ?? NSAppearance(named: .aqua)
            let isDark = app?.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            current = isDark ? .dark : .light
        }
        // Apply initial icon after init completes — NSApp must exist
        DispatchQueue.main.async { [current] in
            IconRenderer.apply(current)
        }
    }

    func persist() {
        UserDefaults.standard.set(current.rawValue, forKey: "markly.theme")
    }
}
