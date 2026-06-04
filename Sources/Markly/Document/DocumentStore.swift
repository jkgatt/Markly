import SwiftUI
import AppKit
import Combine

@MainActor
final class DocumentViewModel: ObservableObject {
    let document: MarkdownDocument

    @Published var debouncedText: String
    @Published var headings: [Heading] = []
    @Published var scrollTarget: String? = nil
    @Published var activeHeadingID: String? = nil

    @Published var sourceLineFromPreview: Int? = nil
    @Published var sourceLineFromEditor: Int? = nil

    @Published var stats: DocumentStats

    private(set) var fileURL: URL?

    private let debounceSubject = PassthroughSubject<String, Never>()
    private let recoverySubject = PassthroughSubject<String, Never>()
    private var cancellables: Set<AnyCancellable> = []

    var text: String {
        get { document.text }
        set {
            objectWillChange.send()
            document.objectWillChange.send()
            document.text = newValue
            debounceSubject.send(newValue)
            recoverySubject.send(newValue)
        }
    }

    init(document: MarkdownDocument, fileURL: URL?) {
        self.document = document
        self.fileURL = fileURL
        self.debouncedText = document.text
        self.headings = HeadingParser.parse(document.text)
        self.stats = DocumentStats(text: document.text)
        installDebouncer()
        restoreIfNeeded()
    }

    func installDebouncer() {
        guard cancellables.isEmpty else { return }
        debounceSubject
            .debounce(for: .milliseconds(160), scheduler: DispatchQueue.main)
            .sink { [weak self] new in
                guard let self else { return }
                self.debouncedText = new
                self.headings = HeadingParser.parse(new)
                self.stats = DocumentStats(text: new)
            }
            .store(in: &cancellables)

        recoverySubject
            .debounce(for: .seconds(2), scheduler: DispatchQueue.main)
            .sink { [weak self] new in
                guard let self else { return }
                RecoveryManager.write(new, for: self.fileURL)
            }
            .store(in: &cancellables)
    }

    func updateFileURL(_ url: URL?) {
        fileURL = url
        RecoveryManager.clear(for: url)
    }

    private func restoreIfNeeded() {
        guard let recovered = RecoveryManager.recover(for: fileURL, currentText: document.text) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let alert = NSAlert()
            alert.messageText = "Unsaved changes recovered"
            alert.informativeText = "Markly found unsaved changes from a previous session for this file. Restore them?"
            alert.addButton(withTitle: "Restore")
            alert.addButton(withTitle: "Discard")
            if alert.runModal() == .alertFirstButtonReturn {
                self.text = recovered
            } else {
                RecoveryManager.clear(for: self.fileURL)
            }
        }
    }

    func jumpToHeading(_ id: String) {
        scrollTarget = id
    }
}

struct DocumentStats: Equatable {
    let words: Int
    let characters: Int
    let readingMinutes: Int

    init(text: String) {
        characters = text.count
        let tokens = text.split { $0 == " " || $0 == "\n" || $0 == "\t" || $0 == "\r" }
        words = tokens.count
        readingMinutes = max(1, Int((Double(words) / 200.0).rounded(.up)))
    }
}
