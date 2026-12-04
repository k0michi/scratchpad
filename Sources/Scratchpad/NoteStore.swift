import Foundation
import Observation

/// Holds the scratchpad text and persists it to disk automatically.
///
/// Every change schedules a debounced write; `flush()` writes immediately
/// (used on quit). There is no save dialog and no file naming: the text
/// always lives at a fixed location.
@MainActor
@Observable
final class NoteStore {
    var text: String {
        didSet {
            guard text != oldValue else { return }
            isDirty = true
            scheduleSave()
        }
    }

    private(set) var isDirty = false
    private(set) var lastSaveError: String?

    let fileURL: URL
    private let debounce: Duration
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    init(fileURL: URL = NoteStore.defaultFileURL, debounce: Duration = .milliseconds(500)) {
        self.fileURL = fileURL
        self.debounce = debounce
        self.text = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
    }

    /// `~/Library/Application Support/Scratchpad/scratchpad.txt`
    static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base
            .appendingPathComponent("Scratchpad", isDirectory: true)
            .appendingPathComponent("scratchpad.txt")
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [debounce] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            self.flush()
        }
    }

    /// Writes the current text to disk right away.
    func flush() {
        pendingSave?.cancel()
        pendingSave = nil
        guard isDirty else { return }
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try text.write(to: fileURL, atomically: true, encoding: .utf8)
            isDirty = false
            lastSaveError = nil
        } catch {
            lastSaveError = error.localizedDescription
        }
    }
}
