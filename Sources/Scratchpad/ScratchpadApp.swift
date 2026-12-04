import AppKit
import SwiftUI

@main
struct ScratchpadApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Scratchpad", id: "main") {
            ContentView(library: appDelegate.library)
        }
        .defaultSize(width: 860, height: 720)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Note") {
                    appDelegate.library.createNote()
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            // Notes save themselves: there is nothing to save.
            CommandGroup(replacing: .saveItem) {}
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let library = NoteLibrary()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Needed when launched via `swift run` (no app bundle).
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        library.flushAll()
    }

    func applicationWillResignActive(_ notification: Notification) {
        library.flushAll()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
