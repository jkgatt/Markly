import AppKit
import CoreGraphics

enum IconRenderer {
    static func image(for theme: Theme, size: CGFloat = 512) -> NSImage {
        let cgImage = makeCGImage(for: theme, size: size)
        let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: size, height: size))
        return nsImage
    }

    static func apply(_ theme: Theme) {
        let img = image(for: theme, size: 512)
        NSApp.applicationIconImage = img
    }

    private static func makeCGImage(for theme: Theme, size: CGFloat) -> CGImage {
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: Int(size),
            height: Int(size),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return blankImage(size: size)
        }

        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high

        let cornerRadius = size * 0.2237
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        let squircle = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

        ctx.saveGState()
        ctx.addPath(squircle)
        ctx.clip()

        // Vertical bg gradient
        let bgGradient = CGGradient(
            colorsSpace: cs,
            colors: [theme.iconBackgroundTop.cgColor, theme.iconBackgroundBottom.cgColor] as CFArray,
            locations: [0, 1]
        )!
        ctx.drawLinearGradient(
            bgGradient,
            start: CGPoint(x: size / 2, y: size),
            end: CGPoint(x: size / 2, y: 0),
            options: []
        )

        // Top inner highlight radial glow
        let glow = CGGradient(
            colorsSpace: cs,
            colors: [
                NSColor(white: 1, alpha: 0.16).cgColor,
                NSColor(white: 1, alpha: 0).cgColor
            ] as CFArray,
            locations: [0, 1]
        )!
        ctx.drawRadialGradient(
            glow,
            startCenter: CGPoint(x: size / 2, y: size * 0.95),
            startRadius: 0,
            endCenter: CGPoint(x: size / 2, y: size * 0.95),
            endRadius: size * 0.65,
            options: []
        )

        // Bottom inner shadow
        let bottomShadow = CGGradient(
            colorsSpace: cs,
            colors: [
                NSColor(white: 0, alpha: 0).cgColor,
                NSColor(white: 0, alpha: 0.16).cgColor
            ] as CFArray,
            locations: [0.65, 1]
        )!
        ctx.drawLinearGradient(
            bottomShadow,
            start: CGPoint(x: size / 2, y: size),
            end: CGPoint(x: size / 2, y: 0),
            options: []
        )

        // Big accent dot — lower-right, swatch style
        // Sized + positioned to mirror the toolbar swatch (accent dot offset toward bottom-right)
        let dotDiameter = size * 0.30
        let dotCenter = CGPoint(x: size * 0.66, y: size * 0.34)
        let dotRect = CGRect(
            x: dotCenter.x - dotDiameter / 2,
            y: dotCenter.y - dotDiameter / 2,
            width: dotDiameter,
            height: dotDiameter
        )
        // Soft outer glow under the dot
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -size * 0.01),
            blur: size * 0.04,
            color: theme.iconAccent.withAlphaComponent(0.55).cgColor
        )
        ctx.setFillColor(theme.iconAccent.cgColor)
        ctx.fillEllipse(in: dotRect)
        ctx.restoreGState()

        // Subtle gradient sheen on accent dot
        ctx.saveGState()
        ctx.addEllipse(in: dotRect)
        ctx.clip()
        let dotSheen = CGGradient(
            colorsSpace: cs,
            colors: [
                NSColor(white: 1, alpha: 0.25).cgColor,
                NSColor(white: 1, alpha: 0).cgColor,
                NSColor(white: 0, alpha: 0.10).cgColor
            ] as CFArray,
            locations: [0, 0.55, 1]
        )!
        ctx.drawLinearGradient(
            dotSheen,
            start: CGPoint(x: dotCenter.x, y: dotRect.maxY),
            end: CGPoint(x: dotCenter.x, y: dotRect.minY),
            options: []
        )
        ctx.restoreGState()

        // "M" glyph upper-left, theme-colored
        NSGraphicsContext.saveGraphicsState()
        let nsctx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.current = nsctx

        let mFontSize: CGFloat = size * 0.42
        let mFont: NSFont = {
            if let f = NSFont(name: "SFProDisplay-Bold", size: mFontSize) { return f }
            if let f = NSFont(name: "SF Pro Display Bold", size: mFontSize) { return f }
            return NSFont.boldSystemFont(ofSize: mFontSize)
        }()
        let mAttrs: [NSAttributedString.Key: Any] = [
            .font: mFont,
            .foregroundColor: theme.iconGlyph,
            .kern: -size * 0.012
        ]
        let mStr = NSAttributedString(string: "M", attributes: mAttrs)
        let mSize = mStr.size()
        let mPoint = CGPoint(
            x: size * 0.16,
            y: size * 0.52 - mSize.height * 0.1
        )
        mStr.draw(at: mPoint)

        NSGraphicsContext.restoreGraphicsState()

        // Inner stroke at very top edge — subtle bright line
        ctx.saveGState()
        let highlightPath = CGMutablePath()
        let inset: CGFloat = max(2, size * 0.004)
        highlightPath.move(to: CGPoint(x: cornerRadius * 0.9, y: size - inset))
        highlightPath.addLine(to: CGPoint(x: size - cornerRadius * 0.9, y: size - inset))
        ctx.setStrokeColor(NSColor(white: 1, alpha: 0.18).cgColor)
        ctx.setLineWidth(max(1, size * 0.002))
        ctx.setLineCap(.round)
        ctx.addPath(highlightPath)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState() // unclip squircle

        // Subtle outer stroke around squircle (very faint)
        ctx.saveGState()
        ctx.addPath(squircle)
        ctx.setStrokeColor(theme.iconStroke.cgColor)
        ctx.setLineWidth(max(1, size * 0.0015))
        ctx.strokePath()
        ctx.restoreGState()

        return ctx.makeImage() ?? blankImage(size: size)
    }

    private static func blankImage(size: CGFloat) -> CGImage {
        let cs = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(
            data: nil,
            width: Int(size),
            height: Int(size),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        return ctx.makeImage()!
    }
}
