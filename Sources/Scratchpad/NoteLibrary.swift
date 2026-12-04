import Foundation
import Observation

/// All notes, stored as `<uuidv7>.txt` files in one directory.
///
/// Notes are ordered newest first. Because IDs are UUIDv7, sorting by ID
/// is sorting by creation time.
@MainActor
@Observable
final class NoteLibrary {
    let directory: URL
    private(set) var notes: [Note] = []

    var selectedID: UUID? {
        didSet { defaults?.set(selectedID?.uuidString, forKey: Self.selectionKey) }
    }

    var selectedNote: Note? {
        notes.first { $0.id == selectedID }
    }

    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private let trash: (URL) throws -> Void
    private let debounce: Duration
    private static let selectionKey = "selectedNoteID"

    /// - Parameters:
    ///   - legacyFileURL: a single-file scratchpad from before multiple notes
    ///     existed; if present it is moved into `directory` as a note.
    ///   - defaults: where the selected note is remembered; `nil` disables it.
    ///   - trash: how a deleted note's file is disposed of (moved to the Trash by default).
    init(
        directory: URL = NoteLibrary.defaultDirectory,
        legacyFileURL: URL? = NoteLibrary.legacyFileURL,
        defaults: UserDefaults? = .standard,
        debounce: Duration = .milliseconds(500),
        trash: @escaping (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
    ) {
        self.directory = directory
        self.defaults = defaults
        self.trash = trash
        self.debounce = debounce

        if let legacyFileURL {
            migrateLegacyFile(at: legacyFileURL)
        }
        load()

        let saved = defaults?.string(forKey: Self.selectionKey).flatMap(UUID.init(uuidString:))
        if let saved, notes.contains(where: { $0.id == saved }) {
            selectedID = saved
        } else if let first = notes.first {
            selectedID = first.id
        } else {
            createNote()
        }
    }

    /// `~/Library/Application Support/Scratchpad/Notes`
    static var defaultDirectory: URL {
        appSupport.appendingPathComponent("Notes", isDirectory: true)
    }

    /// `~/Library/Application Support/Scratchpad/scratchpad.txt` (pre-sidebar storage)
    static var legacyFileURL: URL {
        appSupport.appendingPathComponent("scratchpad.txt")
    }

    private static var appSupport: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Scratchpad", isDirectory: true)
    }

    private func fileURL(for id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString.lowercased()).appendingPathExtension("txt")
    }

    private func load() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil
        )) ?? []
        notes = urls
            .compactMap { url -> Note? in
                guard url.pathExtension == "txt",
                      let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent)
                else { return nil }
                return Note(id: id, contentsOf: url, debounce: debounce)
            }
            .sorted { $0.id.uuidString > $1.id.uuidString }
    }

    private func migrateLegacyFile(at url: URL) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { return }
        let modified = (try? fm.attributesOfItem(atPath: url.path)[.modificationDate]) as? Date
        do {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            try fm.moveItem(at: url, to: fileURL(for: .v7(at: modified ?? Date())))
        } catch {
            // Leave the legacy file where it is; nothing is lost.
        }
    }

    /// Creates an empty note at the top of the list and selects it.
    /// It is written to disk only once something is typed into it.
    @discardableResult
    func createNote() -> Note {
        let id = UUID.v7()
        let note = Note(id: id, fileURL: fileURL(for: id), debounce: debounce)
        notes.insert(note, at: 0)
        selectedID = id
        return note
    }

    /// Moves the note's file to the Trash (so it can be recovered) and
    /// removes it from the list.
    func delete(_ note: Note) {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else { return }
        note.cancelPendingSave()
        if FileManager.default.fileExists(atPath: note.fileURL.path) {
            do {
                try trash(note.fileURL)
            } catch {
                return
            }
        }
        notes.remove(at: index)

        if selectedID == note.id {
            selectedID = notes.isEmpty ? nil : notes[min(index, notes.count - 1)].id
        }
        if notes.isEmpty {
            createNote()
        }
    }

    /// Writes every note with unsaved changes.
    func flushAll() {
        notes.forEach { $0.flush() }
    }
}
