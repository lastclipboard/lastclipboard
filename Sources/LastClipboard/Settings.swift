import AppKit
import Carbon.HIToolbox

/// User settings, saved in UserDefaults.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    private let d = UserDefaults.standard

    @Published var historyLimit: Int { didSet { d.set(historyLimit, forKey: "historyLimit") } }
    @Published var pasteDirectly: Bool { didSet { d.set(pasteDirectly, forKey: "pasteDirectly") } }
    @Published var ignoredApps: [String] { didSet { d.set(ignoredApps, forKey: "ignoredApps") } }
    @Published var hotKeyCode: Int { didSet { d.set(hotKeyCode, forKey: "hotKeyCode") } }
    @Published var hotKeyModifiers: Int { didSet { d.set(hotKeyModifiers, forKey: "hotKeyModifiers") } }
    @Published var hotKeyLabel: String { didSet { d.set(hotKeyLabel, forKey: "hotKeyLabel") } }
    /// Not saved: recording starts again after a restart.
    @Published var paused = false

    var didWelcome: Bool {
        get { d.bool(forKey: "didWelcome") }
        set { d.set(newValue, forKey: "didWelcome") }
    }
    var askedAccessibility: Bool {
        get { d.bool(forKey: "askedAccessibility") }
        set { d.set(newValue, forKey: "askedAccessibility") }
    }

    private init() {
        d.register(defaults: [
            "historyLimit": 200,
            "pasteDirectly": true,
            "ignoredApps": ["com.apple.keychainaccess", "com.apple.Passwords"],
            "hotKeyCode": kVK_ANSI_V,
            "hotKeyModifiers": cmdKey | shiftKey,
            "hotKeyLabel": "⇧⌘V",
        ])
        historyLimit = d.integer(forKey: "historyLimit")
        pasteDirectly = d.bool(forKey: "pasteDirectly")
        ignoredApps = d.stringArray(forKey: "ignoredApps") ?? []
        hotKeyCode = d.integer(forKey: "hotKeyCode")
        hotKeyModifiers = d.integer(forKey: "hotKeyModifiers")
        hotKeyLabel = d.string(forKey: "hotKeyLabel") ?? "⇧⌘V"
    }

    // MARK: Shortcut helpers

    static func carbonModifiers(_ flags: NSEvent.ModifierFlags) -> Int {
        var m = 0
        if flags.contains(.command) { m |= cmdKey }
        if flags.contains(.shift) { m |= shiftKey }
        if flags.contains(.option) { m |= optionKey }
        if flags.contains(.control) { m |= controlKey }
        return m
    }

    static func shortcutLabel(keyCode: UInt16, flags: NSEvent.ModifierFlags, chars: String?) -> String {
        var s = ""
        if flags.contains(.control) { s += "⌃" }
        if flags.contains(.option) { s += "⌥" }
        if flags.contains(.shift) { s += "⇧" }
        if flags.contains(.command) { s += "⌘" }
        let special: [Int: String] = [
            kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Delete: "⌫",
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_DownArrow: "↓", kVK_UpArrow: "↑",
        ]
        if let name = special[Int(keyCode)] {
            s += name
        } else {
            s += (chars ?? "?").uppercased()
        }
        return s
    }
}
