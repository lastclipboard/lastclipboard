# Release guide

## One-time setup (needs the owner's GitHub account)

1. Create a free GitHub organization named `lastclipboard`.
2. Create a public repo `lastclipboard/lastclipboard` and push this project to it.
3. In the repo: Settings → Pages → Source "Deploy from a branch", branch `main`, folder `/docs`.
   The site will be at `https://lastclipboard.github.io/lastclipboard/`.
4. Optional: create a public repo `lastclipboard/homebrew-tap` and put `release/lastclipboard.rb`
   in it as `Casks/lastclipboard.rb`.

## Each release

1. Set `VERSION` in `build.sh`.
2. Run `./build.sh --dmg`.
3. Try the new app once: copy, open with ⇧⌘V, paste.
4. On GitHub: Releases → Draft a new release. Tag `v1.0.0`, attach `build/LastClipboard.dmg`,
   paste the notes below.
5. If the tap exists: update `version` and `sha256` in the cask (`shasum -a 256 build/LastClipboard.dmg`).

The download button on the site points to `releases/latest/download/LastClipboard.dmg`,
so it always gets the newest release. Keep the file name `LastClipboard.dmg`.

---

## Release notes for v1.0.0

**LastClipboard 1.0.0 — first release**

A small, free clipboard history app for the Mac menu bar.

- Remembers the text, links, images and files you copy.
- Press ⇧⌘V to open your history. Type to search, press ↩ to paste.
- ⌘1–⌘9 paste the most recent items at once. ⌥↩ pastes as plain text.
- Pin items you use often. Pinned items are never removed.
- Private: history stays on your Mac, passwords from password managers are skipped,
  and the app makes no network connections.
- Download under 1 MB. macOS 14 or later, Apple silicon and Intel.

**Install**

1. Download `LastClipboard.dmg`, open it, and drag the app to Applications.
2. Open the app. macOS blocks the first launch because the app is not signed with a paid
   Apple certificate. Go to System Settings → Privacy & Security and click **Open Anyway**.
3. To paste straight into your app, allow LastClipboard under Privacy & Security → Accessibility.

**Known limits**

- No automatic updates yet. Check this page for new versions.
- Tested on macOS 27 on Apple silicon. Reports from macOS 14–26 and Intel Macs are welcome.
