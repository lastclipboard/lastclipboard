import SwiftUI
import AppKit
import ServiceManagement
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var store: HistoryStore
    /// Called before and after recording a new shortcut.
    var onShortcutRecording: (Bool) -> Void
    var onClear: () -> Void

    @State private var loginEnabled = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?
    @State private var pasteAllowed = Paster.isAllowed
    @State private var access = ClipboardAccess.current
    @State private var selectedApp: String?

    private let refresh = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()
    private let limits = [50, 100, 200, 500, 1000]

    var body: some View {
        VStack(spacing: 0) {
            header
            Form {
                Section("General") {
                    LabeledContent {
                        ShortcutRecorder(settings: settings, onRecording: onShortcutRecording)
                    } label: { rowLabel("Open LastClipboard", "keyboard", .blue) }
                    Picker(selection: $settings.historyLimit) {
                        ForEach(limits, id: \.self) { Text("\($0) items").tag($0) }
                    } label: { rowLabel("Keep", "clock.arrow.circlepath", .purple) }
                    .onChange(of: settings.historyLimit) { _, _ in store.trim(); store.saveNow() }
                    Toggle(isOn: Binding(
                        get: { loginEnabled },
                        set: { setLogin($0) })) { rowLabel("Open at login", "power", .green) }
                    if let loginError {
                        Text(loginError).font(.caption).foregroundStyle(.red)
                    }
                }

                Section("Pasting") {
                    Toggle(isOn: $settings.pasteDirectly) {
                        rowLabel("Paste straight into the app I am using", "arrow.down.doc.fill", .orange)
                    }
                    if settings.pasteDirectly {
                        LabeledContent {
                            if pasteAllowed {
                                Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                            } else {
                                Button("Allow…") { Paster.requestPermission() }
                            }
                        } label: { rowLabel("Accessibility permission", "accessibility", .blue) }
                        if !pasteAllowed {
                            Text("Without this permission the item is only copied. Press ⌘V yourself to paste it.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Privacy") {
                    LabeledContent { accessLabel } label: { rowLabel("Clipboard access", "lock.shield.fill", .green) }
                    if access == .denied {
                        Text("macOS is blocking LastClipboard from reading the clipboard. Allow it in System Settings → Privacy & Security.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        rowLabel("Never save copies made in these apps", "eye.slash.fill", .gray)
                        List(settings.ignoredApps, id: \.self, selection: $selectedApp) { id in
                            Text(Self.appName(for: id))
                        }
                        .frame(height: 66)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        HStack(spacing: 4) {
                            Button { addApp() } label: { Image(systemName: "plus") }
                            Button { removeApp() } label: { Image(systemName: "minus") }
                                .disabled(selectedApp == nil)
                        }
                    }
                    LabeledContent {
                        Button("Clear History…", role: .destructive) { onClear() }
                            .disabled(store.items.isEmpty)
                    } label: {
                        rowLabel(store.items.count == 1 ? "1 item saved" : "\(store.items.count) items saved",
                                 "tray.full.fill", .red)
                    }
                    Text("Passwords copied from password managers are never saved. Your history stays on this Mac and is never sent anywhere.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            footer
        }
        .frame(width: 480, height: 800)
        .background(VisualEffect().ignoresSafeArea())
        .onReceive(refresh) { _ in
            pasteAllowed = Paster.isAllowed
            access = ClipboardAccess.current
        }
    }

    /// App icon, name and version at the top of the window.
    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text("LastClipboard").font(.system(size: 20, weight: .semibold))
                Text("Version \(Self.version) · Everything you copy, ready to paste again.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    /// Developer credit with links.
    private var footer: some View {
        HStack(spacing: 5) {
            Text("Made by")
            Link("Amrita Chandra Das", destination: URL(string: "https://amrita.bd")!)
            Text("·")
            Link("VideoCutStudio", destination: URL(string: "https://videocutstudio.com")!)
            Text("·")
            Link("GitHub", destination: URL(string: "https://github.com/lastclipboard/lastclipboard")!)
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .padding(.top, 6)
        .padding(.bottom, 12)
    }

    private static let version =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    /// A row title with a small coloured icon tile, like System Settings.
    private func rowLabel(_ title: String, _ symbol: String, _ tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            Text(title)
        }
    }

    @ViewBuilder private var accessLabel: some View {
        switch access {
        case .allowed:
            Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        case .denied:
            Label("Blocked", systemImage: "xmark.circle.fill").foregroundStyle(.red)
        case .ask:
            Label("macOS asks each time", systemImage: "questionmark.circle.fill").foregroundStyle(.orange)
        case .systemDefault:
            Text("macOS default").foregroundStyle(.secondary)
        }
    }

    private func setLogin(_ on: Bool) {
        loginError = nil
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = "Could not change this: \(error.localizedDescription)"
        }
        loginEnabled = SMAppService.mainApp.status == .enabled
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        panel.prompt = "Add"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier, !settings.ignoredApps.contains(id) {
                settings.ignoredApps.append(id)
            }
        }
    }

    private func removeApp() {
        guard let selectedApp else { return }
        settings.ignoredApps.removeAll { $0 == selectedApp }
        self.selectedApp = nil
    }

    static func appName(for bundleID: String) -> String {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        }
        return bundleID
    }
}

/// A button that records a new global shortcut.
struct ShortcutRecorder: View {
    @ObservedObject var settings: AppSettings
    var onRecording: (Bool) -> Void
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button { recording ? stop() : start() } label: {
            Text(recording ? "Press new shortcut…" : settings.hotKeyLabel)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .foregroundStyle(recording ? Color.accentColor : Color.primary)
                .background((recording ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.08)),
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recording ? "Press new shortcut…" : settings.hotKeyLabel)
        .onDisappear { if recording { stop() } }
    }

    private func start() {
        recording = true
        onRecording(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if event.keyCode == 53 { // Esc cancels
                stop()
                return nil
            }
            // A shortcut needs ⌘, ⌃ or ⌥, otherwise it would block normal typing.
            guard !flags.intersection([.command, .control, .option]).isEmpty else {
                NSSound.beep()
                return nil
            }
            settings.hotKeyCode = Int(event.keyCode)
            settings.hotKeyModifiers = AppSettings.carbonModifiers(flags)
            settings.hotKeyLabel = AppSettings.shortcutLabel(
                keyCode: event.keyCode, flags: flags, chars: event.charactersIgnoringModifiers)
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
        onRecording(false)
    }
}

/// Shown once, the first time the app starts.
struct WelcomeView: View {
    @ObservedObject var settings: AppSettings
    var onDone: () -> Void
    @State private var pasteAllowed = Paster.isAllowed
    private let refresh = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 88, height: 88)
                .padding(.top, 4)
            Text("Welcome to LastClipboard")
                .font(.system(size: 24, weight: .bold))
                .padding(.top, 10)
            Text("Everything you copy, ready to paste again.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 3)

            VStack(alignment: .leading, spacing: 16) {
                step("doc.on.doc.fill", .blue, "Copy as usual",
                     "LastClipboard sits in the menu bar and remembers what you copy.")
                step("keyboard.fill", .purple, "Press \(settings.hotKeyLabel)",
                     "Your history opens. Type to search, use ↑ ↓, press ↩ to paste.")
                step("lock.shield.fill", .green, "Private by design",
                     "History stays on this Mac. Passwords from password managers are skipped.")
            }
            .padding(.top, 24)

            HStack(spacing: 12) {
                tile("arrow.down.doc.fill", .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Paste straight into your app").font(.system(size: 13, weight: .semibold))
                    Text("Needs the Accessibility permission. Without it, you press ⌘V yourself.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if pasteAllowed {
                    Label("Allowed", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.green)
                } else {
                    Button("Allow…") { Paster.requestPermission() }
                }
            }
            .padding(12)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.06)))
            .padding(.top, 22)

            Button { onDone() } label: {
                Text("Start Using LastClipboard")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .padding(.top, 20)

            HStack(spacing: 5) {
                Text("Made by")
                Link("Amrita Chandra Das", destination: URL(string: "https://amrita.bd")!)
                Text("·")
                Link("VideoCutStudio", destination: URL(string: "https://videocutstudio.com")!)
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .padding(.top, 12)
        }
        .padding(.horizontal, 32)
        .padding(.top, 20)
        .padding(.bottom, 18)
        .frame(width: 460)
        .background(VisualEffect().ignoresSafeArea())
        .onReceive(refresh) { _ in pasteAllowed = Paster.isAllowed }
    }

    /// A coloured icon tile, like the rows in Settings.
    private func tile(_ symbol: String, _ tint: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(tint.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func step(_ symbol: String, _ tint: Color, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            tile(symbol, tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold))
                Text(text).font(.system(size: 12.5)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}
