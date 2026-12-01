import AppKit
import SwiftUI
import Carbon.HIToolbox

/// A panel that can take keyboard input without making LastClipboard the active app.
/// The app the user was working in stays in front, so the paste goes to it.
final class PopupPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class PopupController: NSObject, NSWindowDelegate {
    let model: PopupModel
    private let store: HistoryStore
    private let panel: PopupPanel
    private var monitor: Any?
    var onOpenSettings: () -> Void = {}
    private static let debug = ProcessInfo.processInfo.environment["LASTCLIPBOARD_DEBUG"] != nil

    init(store: HistoryStore, settings: AppSettings) {
        self.store = store
        model = PopupModel(store: store, settings: settings)
        panel = PopupPanel(
            contentRect: NSRect(origin: .zero, size: PopupView.size),
            styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView],
            backing: .buffered, defer: false)
        super.init()

        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .popUpMenu
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.animationBehavior = .none
        for b in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            panel.standardWindowButton(b)?.isHidden = true
        }
        panel.contentView = NSHostingView(rootView: PopupView(model: model, store: store, settings: settings))
        panel.delegate = self
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() { isVisible ? hide() : show() }

    func show() {
        model.query = ""
        model.selection = 0
        model.focusToken = UUID()
        panel.setFrameOrigin(originNearMouse())
        panel.makeKeyAndOrderFront(nil)
        if monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, event.window === self.panel else { return event }
                if Self.debug { NSLog("LastClipboard debug: key \(event.keyCode)") }
                return self.handle(event) ? nil : event
            }
        }
    }

    func hide() {
        guard panel.isVisible else { return }
        if Self.debug { NSLog("LastClipboard debug: popup hide (key=\(panel.isKeyWindow))") }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        panel.orderOut(nil)
    }

    func windowDidResignKey(_ notification: Notification) { hide() }

    func windowDidBecomeKey(_ notification: Notification) {
        if Self.debug { NSLog("LastClipboard debug: popup became key, first responder \(String(describing: panel.firstResponder))") }
    }

    /// Top-left corner of the popup sits just under the mouse, kept inside the screen.
    private func originNearMouse() -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let size = panel.frame.size
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        var x = mouse.x - 24
        var y = mouse.y - size.height + 16
        if let area = screen?.visibleFrame {
            x = min(max(x, area.minX + 8), area.maxX - size.width - 8)
            y = min(max(y, area.minY + 8), area.maxY - size.height - 8)
        }
        return NSPoint(x: x, y: y)
    }

    // MARK: Keyboard

    private static let digitKeys: [Int: Int] = [
        kVK_ANSI_1: 0, kVK_ANSI_2: 1, kVK_ANSI_3: 2, kVK_ANSI_4: 3, kVK_ANSI_5: 4,
        kVK_ANSI_6: 5, kVK_ANSI_7: 6, kVK_ANSI_8: 7, kVK_ANSI_9: 8,
    ]

    /// Returns true when the key was used by the popup.
    private func handle(_ event: NSEvent) -> Bool {
        // While typing with an input method (Bangla, Chinese, Japanese…), let it finish the word first.
        if let editor = panel.firstResponder as? NSTextView, editor.hasMarkedText() { return false }

        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let cmd = mods.contains(.command)
        let key = Int(event.keyCode)
        let results = model.results

        switch key {
        case kVK_Escape:
            hide()
            return true
        case kVK_DownArrow:
            if !results.isEmpty { model.selection = min(model.selection + 1, results.count - 1) }
            return true
        case kVK_UpArrow:
            model.selection = max(model.selection - 1, 0)
            return true
        case kVK_Return, kVK_ANSI_KeypadEnter:
            if results.indices.contains(model.selection) {
                model.onChoose(results[model.selection], mods.contains(.option))
            }
            return true
        case kVK_Delete where cmd:
            if results.indices.contains(model.selection) {
                store.delete(results[model.selection].id)
                model.selection = max(0, min(model.selection, model.results.count - 1))
            }
            return true
        default:
            break
        }

        guard cmd else { return false }
        if let index = Self.digitKeys[key] {
            if results.indices.contains(index) { model.onChoose(results[index], mods.contains(.option)) }
            return true
        }
        if key == kVK_ANSI_P {
            if results.indices.contains(model.selection) { store.togglePin(results[model.selection].id) }
            return true
        }
        if key == kVK_ANSI_Comma {
            hide()
            onOpenSettings()
            return true
        }
        return false
    }
}
