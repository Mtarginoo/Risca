# Risca

Capture a region of your screen, draw an arrow, and paste the result straight into a conversation. Risca lives in the macOS menu bar and edits images locally. The interface defaults to English and also supports Spanish and Brazilian Portuguese.

**[Download Risca for Mac (.dmg)](https://github.com/Mtarginoo/Risca/releases/latest/download/Risca.dmg)** · [Releases and checksums](https://github.com/Mtarginoo/Risca/releases/latest) · [Contributing](CONTRIBUTING.md)

macOS 14 Sonoma or later · Apple silicon and Intel · [MIT license](LICENSE)

![Risca in action: select a chart, point an arrow at Friday’s peak, label it “Launch day!”, then copy and paste the annotated image into a chat draft.](docs/risca-demo.gif)

*Animated walkthrough using sample data.* [View a still image of the editor](docs/editor.png)

## Installation

1. Download and open **[Risca.dmg](https://github.com/Mtarginoo/Risca/releases/latest/download/Risca.dmg)**. The same file works on Apple silicon and Intel Macs.
2. In Finder, drag **Risca** onto **Applications**. Wait for the copy to finish, then eject the Risca disk image.
3. Open **Applications → Risca**. Look for the **pencil icon in the menu bar** at the top of the screen. Risca runs without a Dock icon.

The download includes the complete app. You can install it without Terminal, Xcode, Homebrew, a GitHub account, or an API key.

### If macOS blocks the first launch

The public build uses an ad hoc signature and has not been notarized by Apple. If macOS cannot verify the developer, check that the download came from this repository. If you trust the download and want to proceed, try opening the app, then go to **System Settings → Privacy & Security → Open Anyway** and confirm. See [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445).

Keep Gatekeeper enabled. If macOS reports malware or a damaged file, stop the installation.

### First capture and screen access

1. Press **Control + Option + 4** (⌃⌥4) or click the pencil and choose **Select area**.
2. On the first request, allow Risca under **System Settings → Privacy & Security → Screen & System Audio Recording**. On some macOS versions this is called **Screen Recording**. Quit and reopen Risca if prompted, then press the shortcut again.
3. Drag a rectangle around the area you want. Draw an arrow or press **T** and click to add text. Press Return to finish typing.
4. Press **⌘C** to copy, then **⌘V** in the destination app. To save a file instead, use **⌘S** and select PNG, JPEG, or TIFF from the format menu.

For an entire display, choose **Full screen**. On a multi-monitor setup, the shortcut captures the display under the pointer. To edit an existing image without granting screen access, choose **Open image**.

## Language

Click the menu bar pencil and open **Settings → Language**. Choose **English**, **Español**, or **Português (Brasil)**. Changes apply immediately and persist across launches. Changing the language keeps your shortcuts and export format. Native macOS dialogs may follow your system language.

## Custom shortcuts

Click the pencil, open **Settings…**, and choose **Add** beside either capture action. Press a single key such as F6 or a key combination. Repeat to assign multiple shortcuts to the same action. Changes are saved automatically. Press Escape to cancel recording or click the minus icon to remove a shortcut.

A global shortcut reserves its keys across apps. Prefer a spare function key over a letter you type often. Some keyboards require Fn to send function keys. Media keys and system-reserved combinations may not reach Risca. If a shortcut shows **Unavailable**, remove it and choose a different key. Capture shortcuts pause while you edit or save.

<img src="docs/shortcuts.png" width="480" alt="Shortcut settings with two example bindings for region capture and one for full screen">

## Editing

| Key | Action |
| --- | --- |
| V or Option-drag | Move the crop without moving the underlying image |
| P, L, A | Freehand, line, arrow |
| R, O | Rectangle, ellipse |
| M, B | Highlight a region, cover a region with solid black |
| T | Click to enter a line of text, then press Return to commit |
| Shift while drawing | Constrain a shape to a square or circle, or align a line or arrow |
| Tab | Reposition the toolbar |
| Command + A | Select the entire image |
| Command + Z / Command + Shift + Z | Undo / redo |
| Command + C or Return | Copy the finished image and close the editor |
| Command + S | Choose a destination and save as PNG, JPEG or TIFF |
| Escape | Cancel text entry or close the editor without saving |

Drag a corner to resize the selection. The color and line weight controls change subsequent annotations. Selected images are exported at their original pixel resolution. The highlighter is translucent. Use solid black to cover sensitive content and verify the image before sharing.

## Privacy

Risca takes a still image on request and processes it on your Mac. It does not record audio, upload screenshots, or collect telemetry. Copying places the finished image on the system clipboard. Other apps with clipboard access may read it.

## Update, quit, or uninstall

Click the pencil and then the power button to quit. To update, quit Risca and replace the app in Applications with the latest download. macOS may ask for screen access again after an update. If a shortcut stops working, check that only one copy of Risca is running.

To uninstall, quit Risca, move the app from Applications to the Trash, and remove its screen recording permission in System Settings. Your saved images remain where you put them.

## Verify a download (optional)

Download [SHA256SUMS](https://github.com/Mtarginoo/Risca/releases/latest/download/SHA256SUMS) from the same release as the DMG. Keep both original filenames in Downloads and run these commands in Terminal.

```bash
cd ~/Downloads
shasum -a 256 -c SHA256SUMS
```

Expect `Risca.dmg: OK`. If the check fails, discard the files and download both again from the same release.

## Build from source

Use macOS 14 or later and Apple Command Line Tools with Swift 6. If needed, run `xcode-select --install` and wait for installation to finish. Quit any running copy of Risca before launching a development build.

```bash
git clone https://github.com/Mtarginoo/Risca.git
cd Risca
./build.sh
open build/Risca.app
```

See the [contributor guide](CONTRIBUTING.md) for tests and universal builds. To report a bug, [open an issue](https://github.com/Mtarginoo/Risca/issues/new) with your macOS version, Mac processor, and steps to reproduce it. Remove sensitive information from any screenshots you share.
