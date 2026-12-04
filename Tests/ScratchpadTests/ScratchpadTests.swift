import Foundation
import Testing
@testable import Scratchpad

@MainActor
struct NoteStoreTests {
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("scratchpad.txt")
    }

    @Test func startsEmptyWhenNoFile() {
        let store = NoteStore(fileURL: tempURL())
        #expect(store.text == "")
        #expect(!store.isDirty)
    }

    @Test func flushWritesAndReloads() throws {
        let url = tempURL()
        let store = NoteStore(fileURL: url)
        store.text = "hello \"world\" -- prompt"
        #expect(store.isDirty)
        store.flush()
        #expect(!store.isDirty)
        #expect(try String(contentsOf: url, encoding: .utf8) == "hello \"world\" -- prompt")
        #expect(NoteStore(fileURL: url).text == "hello \"world\" -- prompt")
    }

    @Test func autosavesAfterDebounce() async throws {
        let url = tempURL()
        let store = NoteStore(fileURL: url, debounce: .milliseconds(20))
        store.text = "autosaved"
        try await Task.sleep(for: .milliseconds(300))
        #expect(!store.isDirty)
        #expect(try String(contentsOf: url, encoding: .utf8) == "autosaved")
    }
}
