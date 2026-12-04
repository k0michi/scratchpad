import AppKit
import SwiftUI

struct ContentView: View {
    @Bindable var library: NoteLibrary

    var body: some View {
        NavigationSplitView {
            List(selection: $library.selectedID) {
                ForEach(library.notes) { note in
                    NoteRow(note: note)
                        .tag(note.id)
                        .contextMenu {
                            Button("Move to Trash", role: .destructive) {
                                library.delete(note)
                            }
                        }
                }
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 220)
            .toolbar {
                ToolbarItem {
                    Button {
                        library.createNote()
                    } label: {
                        Label("New Note", systemImage: "square.and.pencil")
                    }
                    .help("New Note (⌘N)")
                }
            }
        } detail: {
            if let note = library.selectedNote {
                NoteEditor(note: note)
                    // A fresh editor per note: resets selection and undo history.
                    .id(note.id)
            } else {
                Text("No Note Selected")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 480, minHeight: 240)
    }
}

private struct NoteRow: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(note.title.isEmpty ? "New Note" : note.title)
                .foregroundStyle(note.title.isEmpty ? .secondary : .primary)
                .lineLimit(1)
            if let createdAt = note.createdAt {
                Text(createdAt, format: .dateTime.year().month().day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

private struct NoteEditor: View {
    @Bindable var note: Note

    var body: some View {
        VStack(spacing: 0) {
            PlainTextEditor(text: $note.text)
            Divider()
            StatusBar(note: note)
        }
    }
}

private struct StatusBar: View {
    let note: Note

    var body: some View {
        HStack(spacing: 12) {
            Text("\(note.text.count) chars")
            Text("\(lineCount) lines")
            Spacer()
            if let error = note.lastSaveError {
                Label("Save failed: \(error)", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                    .lineLimit(1)
            } else {
                Text(note.isDirty ? "Editing…" : "Saved")
            }
            Button("Copy All") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(note.text, forType: .string)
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
        note.text.isEmpty ? 0 : note.text.reduce(1) { $1 == "\n" ? $0 + 1 : $0 }
    }
}
