# LastClipboard

A small, free clipboard history app for macOS. The last clipboard app you'll ever need.

- Lives in the menu bar. No Dock icon, no account, no cloud.
- Remembers text, links, images and files you copy.
- Press **⇧⌘V** to open your history. Type to search. Press **↩** to paste.
- Your history never leaves your Mac. Passwords from password managers are skipped.
- Download under 1 MB. Needs macOS 14 or later (Apple silicon and Intel).

## Keys

| Key | Action |
|---|---|
| ⇧⌘V | Open or close the history (you can change this in Settings) |
| ↑ ↓ | Move through the list |
| ↩ | Paste the selected item |
| ⌥↩ | Paste as plain text (no formatting) |
| ⌘1 – ⌘9 | Paste one of the first nine items at once |
| ⌘P | Pin or unpin. Pinned items stay at the top and are never removed |
| ⌘⌫ | Delete the selected item |
| ⌘, | Open Settings |
| Esc | Close |

## Install

1. Download `LastClipboard.dmg` from the Releases page and drag the app to Applications.
2. Open it. Because the app is free and not signed with a paid Apple certificate, macOS blocks the first launch.
   Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**. You only do this once.
3. To let LastClipboard paste straight into your app, allow it under
   **System Settings → Privacy & Security → Accessibility**. Without this it still works: the item is copied and you press ⌘V.

### With Homebrew

```bash
brew tap lastclipboard/tap
brew trust --cask lastclipboard/tap/lastclipboard
brew install --cask lastclipboard/tap/lastclipboard
```

Newer Homebrew versions need the `brew trust` line for third-party taps. On older versions, skip it.
You still need the **Open Anyway** step on first launch.

## Privacy

- History is saved only in `~/Library/Application Support/LastClipboard/`, readable only by your user.
- Items marked as secret by password managers (`org.nspasteboard.ConcealedType` and similar) are never saved.
- You can list apps whose copies are never saved, pause saving, and clear the history at any time.
- The app makes no network connections.

## Build from source

You need Xcode 15 or later.

```bash
./build.sh          # makes build/LastClipboard.app
./build.sh --dmg    # also makes build/LastClipboard.dmg
```

The project is a Swift package with no third-party dependencies. You can also open `Package.swift` in Xcode.

Note: every rebuild changes the app's (ad-hoc) signature, so macOS forgets the Accessibility permission.
Remove the old LastClipboard entry in the Accessibility list and add the new build again.

## Code map

| File | What it does |
|---|---|
| `main.swift`, `AppDelegate.swift` | App start, menu bar item, windows, paste flow |
| `ClipboardWatcher.swift` | Checks the clipboard twice a second, reads and writes items |
| `HistoryStore.swift` | Keeps the history, saves it as JSON, enforces the limit |
| `PopupController.swift`, `PopupView.swift` | The history popup and its keyboard control |
| `HotKey.swift` | Global shortcut |
| `Paster.swift` | Sends ⌘V to the app in front |
| `SettingsView.swift` | Settings window, shortcut recorder, welcome window |
| `Settings.swift`, `Models.swift` | Saved settings and the item model |

## Author

Made by [Amrita Chandra Das](https://amrita.bd) ([GitHub](https://github.com/amritadasbijoy)) at [VideoCutStudio](https://videocutstudio.com).
I edit eLearning and screencast videos, and build Mac apps, web tools and Telegram bots.

## License

MIT. See [LICENSE](LICENSE).
