import Foundation
import Observation

/// A single note backed by one plain text file, saved automatically.
///
/// Every change schedules a debounced write; `flush()` writes immediately.
/// A note that has never been typed into is never written, so empty
/// "New Note"s don't litter the disk.
@MainActor
@Observable
final class Note: Identifiable {
    let id: UUID
    let fileURL: URL

    var text: String {
        didSet {
            guard text != oldValue else { return }
            isDirty = true
            scheduleSave()
        }
    }

    private(set) var isDirty = false
    private(set) var lastSaveError: String?

    private let debounce: Duration
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    init(id: UUID, fileURL: URL, text: String = "", debounce: Duration = .milliseconds(500)) {
        self.id = id
        self.fileURL = fileURL
        self.text = text
        self.debounce = debounce
    }

    /// Loads the note stored at `fileURL`.
    convenience init(id: UUID, contentsOf fileURL: URL, debounce: Duration = .milliseconds(500)) {
        let text = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
        self.init(id: id, fileURL: fileURL, text: text, debounce: debounce)
    }

    /// The first non-blank line, used as the note's title in the sidebar.
    var title: String {
        text.split(whereSeparator: \.isNewline)
            .lazy
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
    }

    /// When the note was created, taken from its UUIDv7 ID.
    var createdAt: Date? {
        id.v7Date
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [debounce] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            self.flush()
        }
    }

    /// Drops any pending write (used before deleting the note).
    func cancelPendingSave() {
        pendingSave?.cancel()
        pendingSave = nil
    }

    /// Writes the current text to disk right away.
    func flush() {
        cancelPendingSave()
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
