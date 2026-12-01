import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = AppSettings.shared
    private var store: HistoryStore!
    private var watcher: ClipboardWatcher!
    private var popup: PopupController!
    private let hotKey = HotKey()
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var welcomeWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = HistoryStore(settings: settings)
        watcher = ClipboardWatcher(store: store, settings: settings)
        popup = PopupController(store: store, settings: settings)
        popup.model.onChoose = { [weak self] item, plain in self?.choose(item, plainText: plain) }
        popup.onOpenSettings = { [weak self] in self?.openSettings() }

        setUpStatusItem()
        hotKey.action = { [weak self] in self?.popup.toggle() }
        registerHotKey()
        watcher.start()

        let args = CommandLine.arguments
        if (!settings.didWelcome && !args.contains("--no-welcome")) || args.contains("--show-welcome") { showWelcome() }
        // Used when testing the app from the command line.
        if args.contains("--show-popup") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.popup.show() } }
        if args.contains("--show-settings") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.openSettings() } }
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.saveNow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        popup.show()
        return false
    }

    // MARK: Paste

    private func choose(_ item: ClipItem, plainText: Bool) {
        watcher.write(item, plainText: plainText)
        store.touch(item.id)
        popup.hide()

        guard settings.pasteDirectly else { return }
        if Paster.isAllowed {
            // Give the app in front a moment to take the keyboard back.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { Paster.sendPaste() }
        } else if !settings.askedAccessibility {
            settings.askedAccessibility = true
            Paster.requestPermission()
        }
    }

    // MARK: Shortcut

    private func registerHotKey() {
        let ok = hotKey.register(keyCode: settings.hotKeyCode, modifiers: settings.hotKeyModifiers)
        if !ok { NSLog("LastClipboard: shortcut \(settings.hotKeyLabel) could not be registered") }
    }

    // MARK: Menu bar

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        updateStatusIcon()
    }

    private func updateStatusIcon() {
        let name = settings.paused ? "pause.circle" : "clipboard"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "LastClipboard")
        image?.isTemplate = true
        statusItem.button?.image = image
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let open = menu.addItem(withTitle: "Open Clipboard History", action: #selector(openPopup), keyEquivalent: "")
        open.target = self
        let hint = NSMenuItem(title: "Shortcut: \(settings.hotKeyLabel)", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        menu.addItem(.separator())
        let pause = menu.addItem(withTitle: settings.paused ? "Resume Saving Copies" : "Pause Saving Copies",
                                 action: #selector(togglePause), keyEquivalent: "")
        pause.target = self
        let clear = menu.addItem(withTitle: "Clear History…", action: #selector(clearHistory), keyEquivalent: "")
        clear.target = self
        menu.addItem(.separator())
        let prefs = menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        prefs.target = self
        let about = menu.addItem(withTitle: "About LastClipboard", action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit LastClipboard", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func openPopup() {
        // Wait for the menu to close, otherwise the popup loses the keyboard at once.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self.popup.show() }
    }

    @objc private func togglePause() {
        settings.paused.toggle()
        updateStatusIcon()
    }

    @objc func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear clipboard history?"
        alert.informativeText = "This removes saved items from this Mac. It cannot be undone."
        alert.addButton(withTitle: "Clear, Keep Pinned")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Clear Everything")
        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertFirstButtonReturn: store.clear(keepPinned: true)
        case .alertThirdButtonReturn: store.clear(keepPinned: false)
        default: break
        }
        store.saveNow()
    }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: center,
        ]
        let credits = NSMutableAttributedString()
        func add(_ text: String, link: String? = nil) {
            var attrs = base
            if let link, let url = URL(string: link) { attrs[.link] = url }
            credits.append(NSAttributedString(string: text, attributes: attrs))
        }
        add("Free and open source.\nYour clipboard history never leaves this Mac.\n\nDeveloped by ")
        add("Amrita Chandra Das", link: "https://amrita.bd")
        add("\nVideo editing, Mac apps,\nweb tools and Telegram bots\n")
        add("amrita.bd", link: "https://amrita.bd")
        add("  ·  ")
        add("videocutstudio.com", link: "https://videocutstudio.com")
        add("  ·  ")
        add("GitHub", link: "https://github.com/lastclipboard/lastclipboard")
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    // MARK: Windows

    @objc func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView(
                settings: settings, store: store,
                onShortcutRecording: { [weak self] recording in
                    guard let self else { return }
                    if recording { self.hotKey.unregister() } else { self.registerHotKey() }
                },
                onClear: { [weak self] in self?.clearHistory() })
            settingsWindow = makeWindow(title: "LastClipboard Settings", content: view)
        }
        present(settingsWindow)
    }

    private func showWelcome() {
        let view = WelcomeView(settings: settings) { [weak self] in
            self?.settings.didWelcome = true
            self?.welcomeWindow?.close()
        }
        welcomeWindow = makeWindow(title: "LastClipboard", content: view)
        present(welcomeWindow)
    }

    private func makeWindow<V: View>(title: String, content: V) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.title = title
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private func present(_ window: NSWindow?) {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
