# Contributing to Risca

Fork the repository, create a branch, and describe the change and your test results in a pull request. Use sample images for screenshots and bug reports. Write documentation in English and provide interface strings in English, Spanish, and Brazilian Portuguese.

## Setup

Use a Mac running macOS 14 or later with Apple Command Line Tools and Swift 6. Run `xcode-select --install` to install the tools if necessary. Risca uses AppKit, SwiftUI, ScreenCaptureKit, and Carbon hotkeys. There are no third-party dependencies.

Run these commands from the repository root.

| Command | Result |
| --- | --- |
| `./build.sh` | Build and sign `build/Risca.app` for the current CPU architecture. |
| `open build/Risca.app` | Start the local menu bar app. Quit any other running copy first. |
| `./test.sh` | Run the tests and write example images under `build/`. |
| `./build.sh --universal` | Build and verify both arm64 and x86_64 slices. |
| `./package.sh` | Build a universal app, verify the disk image, and write `dist/Risca.dmg` and `dist/SHA256SUMS`. |

## Project layout

- `Risca.swift` manages the menu bar, capture permissions, screenshots, and editor windows.
- `Language.swift` defines the supported languages and interface text. Keep system permission descriptions in `Resources/*.lproj/InfoPlist.strings` in sync.
- `Keys.swift` handles global shortcuts, conflicts, and persistence.
- `Editor.swift` handles selection, annotations, undo, clipboard output, and saving.
- `Drawing.swift` renders annotations, maps screen coordinates to pixels, and encodes images.
- `Icon.swift` generates the app icon during the build.

## Verification

GitHub Actions runs the test suite and universal build on macOS. Tests use synthetic pixels, isolated preferences, and a private pasteboard. They temporarily register F19 and Control + Option + F20. Free those shortcuts before testing. The tests do not capture your desktop.

Before releasing, check the following on a Mac.

1. Open a non-sensitive test image and verify cropping, text entry, undo, and redo.
2. Grant screen access and capture a region and a full display. Check the result on a Retina display and, if available, a second monitor.
3. Copy the image and choose **File → New from Clipboard** in Preview. Save and reopen each export format.
4. Bind two shortcuts to one action, restart Risca, and verify both. Remove them and check that the keys are available to other apps.
5. Mount the DMG and verify that the app copies into Applications. Publish only the DMG and its checksum alongside the release notes.

Keep private signing material, personal screenshots, and generated build artifacts out of Git.
