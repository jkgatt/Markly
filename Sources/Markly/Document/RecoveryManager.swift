import Foundation
import CryptoKit

enum RecoveryManager {
    private static var dir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = base.appendingPathComponent("Markly/recovery", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func key(for fileURL: URL) -> String {
        let digest = SHA256.hash(data: Data(fileURL.standardizedFileURL.path.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func snapshotURL(for fileURL: URL) -> URL {
        dir.appendingPathComponent(key(for: fileURL)).appendingPathExtension("md")
    }

    static func write(_ text: String, for fileURL: URL?) {
        guard let fileURL else { return }
        let disk = (try? String(contentsOf: fileURL, encoding: .utf8))
        if text == (disk ?? "") {
            clear(for: fileURL)
            return
        }
        try? text.data(using: .utf8)?.write(to: snapshotURL(for: fileURL), options: .atomic)
    }

    static func clear(for fileURL: URL?) {
        guard let fileURL else { return }
        try? FileManager.default.removeItem(at: snapshotURL(for: fileURL))
    }

    static func recover(for fileURL: URL?, currentText: String) -> String? {
        guard let fileURL else { return nil }
        let snap = snapshotURL(for: fileURL)
        guard let recovered = try? String(contentsOf: snap, encoding: .utf8),
              recovered != currentText else { return nil }
        return recovered
    }
}
