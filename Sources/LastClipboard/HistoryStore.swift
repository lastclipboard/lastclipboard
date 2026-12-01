import AppKit

/// Keeps the clipboard history in memory and on disk.
/// Everything is stored only on this Mac, in Application Support.
final class HistoryStore: ObservableObject {
    /// Newest first.
    @Published private(set) var items: [ClipItem] = []

    let dir: URL
    let imagesDir: URL
    private let file: URL
    private let settings: AppSettings
    private var pendingSave: DispatchWorkItem?

    init(settings: AppSettings) {
        self.settings = settings
        let fm = FileManager.default
        if let custom = ProcessInfo.processInfo.environment["LASTCLIPBOARD_DATA_DIR"], !custom.isEmpty {
            dir = URL(fileURLWithPath: custom)
        } else {
            let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            dir = base.appendingPathComponent("LastClipboard")
        }
        imagesDir = dir.appendingPathComponent("images")
        file = dir.appendingPathComponent("history.json")
        try? fm.createDirectory(at: imagesDir, withIntermediateDirectories: true,
                                attributes: [.posixPermissions: 0o700])
        try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)
        load()
    }

    // MARK: Reading

    /// Pinned items first, then newest first. Filtered by the search text.
    func results(matching query: String) -> [ClipItem] {
        let q = query.trimmingCharacters(in: .whitespaces)
        let base = q.isEmpty ? items : items.filter { $0.searchText.localizedCaseInsensitiveContains(q) }
        return base.filter { $0.pinned } + base.filter { !$0.pinned }
    }

    func imageURL(for item: ClipItem) -> URL? {
        item.imageFile.map { imagesDir.appendingPathComponent($0) }
    }

    // MARK: Changing

    /// Adds a new item. If the same content is already saved, it moves to the top instead.
    func add(_ new: ClipItem, imageData: Data? = nil) {
        if let i = items.firstIndex(where: { $0.hash == new.hash }) {
            var old = items.remove(at: i)
            old.date = new.date
            old.app = new.app ?? old.app
            items.insert(old, at: 0)
        } else {
            var item = new
            if let imageData {
                let name = item.id.uuidString + ".png"
                let url = imagesDir.appendingPathComponent(name)
                do {
                    try imageData.write(to: url, options: .atomic)
                    try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
                    item.imageFile = name
                } catch {
                    NSLog("LastClipboard: could not save image: \(error.localizedDescription)")
                    return
                }
            }
            items.insert(item, at: 0)
            trim()
        }
        scheduleSave()
    }

    /// Marks an item as just used, so it moves to the top.
    func touch(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        var item = items.remove(at: i)
        item.date = Date()
        items.insert(item, at: 0)
        scheduleSave()
    }

    func togglePin(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].pinned.toggle()
        trim()
        scheduleSave()
    }

    func delete(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        removeImage(of: items[i])
        items.remove(at: i)
        scheduleSave()
    }

    func clear(keepPinned: Bool) {
        for item in items where !(keepPinned && item.pinned) { removeImage(of: item) }
        items = keepPinned ? items.filter { $0.pinned } : []
        scheduleSave()
    }

    /// Removes the oldest unpinned items above the limit.
    func trim() {
        let limit = max(settings.historyLimit, 1)
        var unpinnedSeen = 0
        var kept: [ClipItem] = []
        for item in items {
            if item.pinned {
                kept.append(item)
            } else if unpinnedSeen < limit {
                unpinnedSeen += 1
                kept.append(item)
            } else {
                removeImage(of: item)
            }
        }
        if kept.count != items.count { items = kept }
    }

    private func removeImage(of item: ClipItem) {
        if let url = imageURL(for: item) { try? FileManager.default.removeItem(at: url) }
    }

    // MARK: Disk

    private func load() {
        guard let data = try? Data(contentsOf: file) else { return }
        do {
            let dec = JSONDecoder()
            dec.dateDecodingStrategy = .iso8601
            items = try dec.decode([ClipItem].self, from: data).sorted { $0.date > $1.date }
        } catch {
            // Keep the unreadable file so nothing is lost silently.
            let backup = dir.appendingPathComponent("history-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: file, to: backup)
            NSLog("LastClipboard: history file could not be read, moved to \(backup.lastPathComponent)")
        }
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow() }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        do {
            let enc = JSONEncoder()
            enc.dateEncodingStrategy = .iso8601
            let data = try enc.encode(items)
            try data.write(to: file, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        } catch {
            NSLog("LastClipboard: could not save history: \(error.localizedDescription)")
        }
    }
}
