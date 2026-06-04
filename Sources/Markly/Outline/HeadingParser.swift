import Foundation

struct Heading: Identifiable, Equatable {
    let id: String
    let level: Int
    let text: String
    let line: Int
}

enum HeadingParser {
    static func parse(_ source: String) -> [Heading] {
        var results: [Heading] = []
        var inFence = false
        var fenceMarker: Character = "`"
        var slugCount: [String: Int] = [:]
        let lines = source.split(separator: "\n", omittingEmptySubsequences: false)
        for (idx, rawLine) in lines.enumerated() {
            let line = String(rawLine)
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                let marker: Character = trimmed.first == "~" ? "~" : "`"
                if inFence && marker == fenceMarker {
                    inFence = false
                } else if !inFence {
                    inFence = true
                    fenceMarker = marker
                }
                continue
            }
            if inFence { continue }
            guard let head = parseATX(line) else { continue }
            let base = slug(head.text)
            let occurrence = (slugCount[base] ?? 0)
            slugCount[base] = occurrence + 1
            let id = occurrence == 0 ? base : "\(base)-\(occurrence)"
            results.append(Heading(id: id, level: head.level, text: head.text, line: idx))
        }
        return results
    }

    private static func parseATX(_ line: String) -> (level: Int, text: String)? {
        var i = line.startIndex
        while i < line.endIndex, line[i] == " " { i = line.index(after: i) }
        var hashes = 0
        while i < line.endIndex, line[i] == "#", hashes < 6 {
            hashes += 1
            i = line.index(after: i)
        }
        guard hashes >= 1 else { return nil }
        guard i == line.endIndex || line[i] == " " || line[i] == "\t" else { return nil }
        let text = line[i...].trimmingCharacters(in: .whitespaces)
            .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
            .trimmingCharacters(in: .whitespaces)
        if text.isEmpty { return nil }
        return (hashes, text)
    }

    static func slug(_ text: String) -> String {
        let lower = text.lowercased()
        var out = ""
        var lastDash = false
        for scalar in lower.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                out.unicodeScalars.append(scalar)
                lastDash = false
            } else if scalar == " " || scalar == "-" || scalar == "_" {
                if !lastDash && !out.isEmpty { out.append("-") }
                lastDash = true
            }
        }
        if out.hasSuffix("-") { out.removeLast() }
        return out.isEmpty ? "section" : out
    }
}
