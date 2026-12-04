import Foundation
import Testing
@testable import Scratchpad

private func tempDirectory() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
}

struct UUIDv7Tests {
    @Test func hasVersionAndVariantBits() {
        let id = UUID.v7()
        #expect(id.version == 7)
        #expect(id.uuid.8 & 0xC0 == 0x80)
    }

    @Test func embedsTimestamp() throws {
        let date = Date(timeIntervalSince1970: 1_764_806_400.123)
        let decoded = try #require(UUID.v7(at: date).v7Date)
        #expect(abs(decoded.timeIntervalSince(date)) < 0.001)
    }

    @Test func sortsByCreationTime() {
        let older = UUID.v7(at: Date(timeIntervalSince1970: 1_000))
        let newer = UUID.v7(at: Date(timeIntervalSince1970: 1_001))
        #expect(older.uuidString < newer.uuidString)
    }

    @Test func nonV7HasNoDate() {
        #expect(UUID(uuidString: "6ba7b810-9dad-41d1-80b4-00c04fd430c8")!.v7Date == nil)
    }
}

@MainActor
struct NoteTests {
    @Test func flushWritesAndReloads() throws {
        let url = tempDirectory().appendingPathComponent("note.txt")
        let note = Note(id: .v7(), fileURL: url)
        note.text = "hello \"world\" -- prompt"
        #expect(note.isDirty)
        note.flush()
        #expect(!note.isDirty)
        #expect(Note(id: note.id, contentsOf: url).text == "hello \"world\" -- prompt")
    }

    @Test func autosavesAfterDebounce() async throws {
        let url = tempDirectory().appendingPathComponent("note.txt")
        let note = Note(id: .v7(), fileURL: url, debounce: .milliseconds(20))
        note.text = "autosaved"
        try await Task.sleep(for: .milliseconds(300))
        #expect(!note.isDirty)
        #expect(try String(contentsOf: url, encoding: .utf8) == "autosaved")
    }

    @Test func titleIsFirstNonBlankLine() {
        let note = Note(id: .v7(), fileURL: tempDirectory(), text: "\n   \n  Summarize this  \nbody")
        #expect(note.title == "Summarize this")
    }
}

@MainActor
struct NoteLibraryTests {
    private func makeLibrary(_ dir: URL, legacy: URL? = nil) -> NoteLibrary {
        NoteLibrary(
            directory: dir, legacyFileURL: legacy, defaults: nil,
            trash: { try FileManager.default.removeItem(at: $0) }
        )
    }

    @Test func startsWithOneUnsavedNote() throws {
        let dir = tempDirectory()
        let library = makeLibrary(dir)
        #expect(library.notes.count == 1)
        #expect(library.selectedID == library.notes[0].id)
        #expect(!FileManager.default.fileExists(atPath: dir.path))
    }

    @Test func savesNotesAsUUIDv7Files() throws {
        let dir = tempDirectory()
        let library = makeLibrary(dir)
        library.notes[0].text = "first"
        let second = library.createNote()
        second.text = "second"
        library.flushAll()

        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(files.count == 2)
        for file in files {
            let id = try #require(UUID(uuidString: String(file.dropLast(4))))
            #expect(id.version == 7)
            #expect(file.hasSuffix(".txt"))
        }

        let reloaded = makeLibrary(dir)
        #expect(reloaded.notes.map(\.text).sorted() == ["first", "second"])
    }

    @Test func listsNewestFirst() throws {
        let dir = tempDirectory()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (seconds, text) in [(1_000.0, "old"), (2_000.0, "new")] {
            let id = UUID.v7(at: Date(timeIntervalSince1970: seconds))
            try text.write(
                to: dir.appendingPathComponent("\(id.uuidString.lowercased()).txt"),
                atomically: true, encoding: .utf8
            )
        }
        let library = makeLibrary(dir)
        #expect(library.notes.map(\.text) == ["new", "old"])
        #expect(library.selectedNote?.text == "new")
    }

    @Test func deleteRemovesFileAndSelectsNeighbor() throws {
        let dir = tempDirectory()
        let library = makeLibrary(dir)
        let a = library.notes[0]
        a.text = "a"
        let b = library.createNote()
        b.text = "b"
        library.flushAll()

        library.delete(b)
        #expect(!FileManager.default.fileExists(atPath: b.fileURL.path))
        #expect(library.notes.map(\.id) == [a.id])
        #expect(library.selectedID == a.id)

        library.delete(a)
        #expect(library.notes.count == 1)
        #expect(library.selectedNote?.text == "")
    }

    @Test func migratesLegacySingleFile() throws {
        let root = tempDirectory()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let legacy = root.appendingPathComponent("scratchpad.txt")
        try "legacy text".write(to: legacy, atomically: true, encoding: .utf8)

        let library = makeLibrary(root.appendingPathComponent("Notes"), legacy: legacy)
        #expect(library.notes.map(\.text) == ["legacy text"])
        #expect(!FileManager.default.fileExists(atPath: legacy.path))
    }
}
