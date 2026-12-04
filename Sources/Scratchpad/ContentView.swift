import AppKit
import SwiftUI

struct ContentView: View {
    @Bindable var store: NoteStore

    var body: some View {
        VStack(spacing: 0) {
            PlainTextEditor(text: $store.text)
            Divider()
            StatusBar(store: store)
        }
        .frame(minWidth: 320, minHeight: 200)
    }
}

private struct StatusBar: View {
    let store: NoteStore

    var body: some View {
        HStack(spacing: 12) {
            Text("\(store.text.count) chars")
            Text("\(lineCount) lines")
            Spacer()
            if let error = store.lastSaveError {
                Label("Save failed: \(error)", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                    .lineLimit(1)
            } else {
                Text(store.isDirty ? "Editing…" : "Saved")
            }
            Button("Copy All") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(store.text, forType: .string)
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .buttonStyle(.borderless)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
    }

    private var lineCount: Int {
        store.text.isEmpty ? 0 : store.text.reduce(1) { $1 == "\n" ? $0 + 1 : $0 }
    }
}
