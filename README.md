# Scratchpad

A tiny macOS scratch pad that saves itself. No save dialog, no file names —
open it, type, close it. The text is still there next time.

Built for the "I just need somewhere to type" moments, such as assembling an
LLM prompt, without launching a full text editor.

## Features

- Autosaves (debounced) while you type, and on deactivate / quit
- Plain text, monospaced, with smart quotes / dashes / autocorrect disabled
- Character and line counts, plus **Copy All** (`⇧⌘C`)
- Find bar (`⌘F`), undo

The text is stored at:

```
~/Library/Application Support/Scratchpad/scratchpad.txt
```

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
