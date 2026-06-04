#!/usr/bin/env swift
// Renders the static .icns icon (dark theme). Runtime icon swap is handled
// in Sources/Markly/Theme/IconRenderer.swift.

import AppKit
import CoreGraphics

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
let themeName = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "dark"
let size: CGFloat = 1024

struct ThemeColors {
    let bgTop: NSColor
    let bgBottom: NSColor
    let accent: NSColor
    let stroke: NSColor
    let glyph: NSColor
}

func colors(for name: String) -> ThemeColors {
    switch name {
    case "light":
        return ThemeColors(
            bgTop: NSColor(srgbRed: 0.99, green: 0.99, blue: 1.00, alpha: 1),
            bgBottom: NSColor(srgbRed: 0.92, green: 0.93, blue: 0.96, alpha: 1),
            accent: NSColor(srgbRed: 0.18, green: 0.43, blue: 0.96, alpha: 1),
            stroke: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.10),
            glyph: NSColor(srgbRed: 0.12, green: 0.14, blue: 0.20, alpha: 1)
        )
    case "sepia":
        return ThemeColors(
            bgTop: NSColor(srgbRed: 0.98, green: 0.94, blue: 0.83, alpha: 1),
            bgBottom: NSColor(srgbRed: 0.90, green: 0.83, blue: 0.66, alpha: 1),
            accent: NSColor(srgbRed: 0.65, green: 0.36, blue: 0.09, alpha: 1),
            stroke: NSColor(srgbRed: 0.55, green: 0.42, blue: 0.20, alpha: 0.35),
            glyph: NSColor(srgbRed: 0.30, green: 0.20, blue: 0.10, alpha: 1)
        )
    case "solarized":
        return ThemeColors(
            bgTop: NSColor(srgbRed: 0.04, green: 0.23, blue: 0.27, alpha: 1),
            bgBottom: NSColor(srgbRed: 0.00, green: 0.13, blue: 0.17, alpha: 1),
            accent: NSColor(srgbRed: 0.15, green: 0.55, blue: 0.82, alpha: 1),
            stroke: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12),
            glyph: NSColor(srgbRed: 0.99, green: 0.96, blue: 0.89, alpha: 1)
        )
    case "nord":
        return ThemeColors(
            bgTop: NSColor(srgbRed: 0.24, green: 0.27, blue: 0.34, alpha: 1),
            bgBottom: NSColor(srgbRed: 0.15, green: 0.17, blue: 0.21, alpha: 1),
            accent: NSColor(srgbRed: 0.53, green: 0.75, blue: 0.82, alpha: 1),
            stroke: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12),
            glyph: NSColor(srgbRed: 0.93, green: 0.94, blue: 0.96, alpha: 1)
        )
    default: // dark
        return ThemeColors(
            bgTop: NSColor(srgbRed: 0.16, green: 0.18, blue: 0.22, alpha: 1),
            bgBottom: NSColor(srgbRed: 0.08, green: 0.09, blue: 0.12, alpha: 1),
            accent: NSColor(srgbRed: 0.43, green: 0.63, blue: 1.00, alpha: 1),
            stroke: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12),
            glyph: NSColor(srgbRed: 0.95, green: 0.96, blue: 0.99, alpha: 1)
        )
    }
}

let t = colors(for: themeName)
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil, width: Int(size), height: Int(size),
    bitsPerComponent: 8, bytesPerRow: 0, space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("ctx") }
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

let cornerRadius = size * 0.2237
let rect = CGRect(x: 0, y: 0, width: size, height: size)
let squircle = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

ctx.saveGState()
ctx.addPath(squircle)
ctx.clip()

// Background gradient
let bgGradient = CGGradient(colorsSpace: cs,
    colors: [t.bgTop.cgColor, t.bgBottom.cgColor] as CFArray,
    locations: [0, 1])!
ctx.drawLinearGradient(bgGradient,
    start: CGPoint(x: size/2, y: size),
    end: CGPoint(x: size/2, y: 0),
    options: [])

// Top inner radial glow
let glow = CGGradient(colorsSpace: cs,
    colors: [NSColor(white: 1, alpha: 0.16).cgColor, NSColor(white: 1, alpha: 0).cgColor] as CFArray,
    locations: [0, 1])!
ctx.drawRadialGradient(glow,
    startCenter: CGPoint(x: size/2, y: size*0.95),
    startRadius: 0,
    endCenter: CGPoint(x: size/2, y: size*0.95),
    endRadius: size*0.65,
    options: [])

// Bottom inner shadow
let bottomShadow = CGGradient(colorsSpace: cs,
    colors: [NSColor(white: 0, alpha: 0).cgColor, NSColor(white: 0, alpha: 0.16).cgColor] as CFArray,
    locations: [0.65, 1])!
ctx.drawLinearGradient(bottomShadow,
    start: CGPoint(x: size/2, y: size),
    end: CGPoint(x: size/2, y: 0),
    options: [])

// Accent dot
let dotDiameter = size * 0.30
let dotCenter = CGPoint(x: size * 0.66, y: size * 0.34)
let dotRect = CGRect(
    x: dotCenter.x - dotDiameter/2,
    y: dotCenter.y - dotDiameter/2,
    width: dotDiameter, height: dotDiameter)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -size*0.01),
              blur: size*0.04,
              color: t.accent.withAlphaComponent(0.55).cgColor)
ctx.setFillColor(t.accent.cgColor)
ctx.fillEllipse(in: dotRect)
ctx.restoreGState()

ctx.saveGState()
ctx.addEllipse(in: dotRect)
ctx.clip()
let dotSheen = CGGradient(colorsSpace: cs,
    colors: [NSColor(white: 1, alpha: 0.25).cgColor,
             NSColor(white: 1, alpha: 0).cgColor,
             NSColor(white: 0, alpha: 0.10).cgColor] as CFArray,
    locations: [0, 0.55, 1])!
ctx.drawLinearGradient(dotSheen,
    start: CGPoint(x: dotCenter.x, y: dotRect.maxY),
    end: CGPoint(x: dotCenter.x, y: dotRect.minY),
    options: [])
ctx.restoreGState()

// M glyph upper-left
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
let mFontSize: CGFloat = size * 0.42
let mFont: NSFont = {
    if let f = NSFont(name: "SFProDisplay-Bold", size: mFontSize) { return f }
    if let f = NSFont(name: "SF Pro Display Bold", size: mFontSize) { return f }
    return NSFont.boldSystemFont(ofSize: mFontSize)
}()
let mAttrs: [NSAttributedString.Key: Any] = [
    .font: mFont,
    .foregroundColor: t.glyph,
    .kern: -size * 0.012
]
let mStr = NSAttributedString(string: "M", attributes: mAttrs)
let mSize = mStr.size()
mStr.draw(at: CGPoint(x: size * 0.16, y: size * 0.52 - mSize.height * 0.1))
NSGraphicsContext.restoreGraphicsState()

// Inner top highlight line
ctx.saveGState()
let hp = CGMutablePath()
let inset: CGFloat = max(2, size * 0.004)
hp.move(to: CGPoint(x: cornerRadius * 0.9, y: size - inset))
hp.addLine(to: CGPoint(x: size - cornerRadius * 0.9, y: size - inset))
ctx.setStrokeColor(NSColor(white: 1, alpha: 0.18).cgColor)
ctx.setLineWidth(max(1, size * 0.002))
ctx.setLineCap(.round)
ctx.addPath(hp)
ctx.strokePath()
ctx.restoreGState()

ctx.restoreGState() // unclip

// Outer stroke around squircle
ctx.saveGState()
ctx.addPath(squircle)
ctx.setStrokeColor(t.stroke.cgColor)
ctx.setLineWidth(max(1, size * 0.0015))
ctx.strokePath()
ctx.restoreGState()

guard let img = ctx.makeImage() else { fatalError("img") }
let bitmap = NSBitmapImageRep(cgImage: img)
guard let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("png") }
try png.write(to: URL(fileURLWithPath: outPath))
print("wrote \(outPath) [theme=\(themeName)] (\(png.count) bytes)")
