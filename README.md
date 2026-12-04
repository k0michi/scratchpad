# Scratchpad

A tiny macOS scratch pad that saves itself. No save dialog, no file names —
open it, type, close it. The text is still there next time.

Built for the "I just need somewhere to type" moments, such as assembling an
LLM prompt, without launching a full text editor.

## Features

- Autosaves (debounced) while you type, and on deactivate / quit
- Multiple notes in a sidebar; **New Note** (`⌘N`), **Move to Trash** from the context menu
- Plain text, monospaced, with smart quotes / dashes / autocorrect disabled
- Character and line counts, plus **Copy All** (`⇧⌘C`)
- Find bar (`⌘F`), undo

Each note is a plain text file named by a UUIDv7 (so names sort by creation time):

```
~/Library/Application Support/Scratchpad/Notes/<uuidv7>.txt
```

A note that is never typed into is never written. A pre-sidebar
`Scratchpad/scratchpad.txt` is moved into `Notes/` on first launch.

## Development

Requires Xcode 26 / Swift 6.3, macOS 14+.

```bash
swift run          # run from source
swift test         # run tests
open Package.swift # open in Xcode
```

## Build the app

```bash
scripts/bundle.sh            # -> build/Scratchpad.app
scripts/bundle.sh --install  # also copies it to /Applications
```

## Release

CI (`.github/workflows/ci.yml`) builds and tests every push and PR. Pushing an
`x.y.z` tag also builds the app and attaches `Scratchpad-x.y.z.zip` to a GitHub
release; the app's version comes from that tag.

```bash
git tag 0.1.0 && git push origin 0.1.0
```
