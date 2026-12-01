import SwiftUI
import AppKit

final class PopupModel: ObservableObject {
    @Published var query = "" { didSet { selection = 0 } }
    @Published var selection = 0
    /// Changes every time the popup opens, so the search field takes focus again.
    @Published var focusToken = UUID()

    let store: HistoryStore
    let settings: AppSettings
    var onChoose: (ClipItem, Bool) -> Void = { _, _ in }

    init(store: HistoryStore, settings: AppSettings) {
        self.store = store
        self.settings = settings
    }

    var results: [ClipItem] { store.results(matching: query) }
}

/// Blurred window background, like Spotlight.
struct VisualEffect: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .popover
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct PopupView: View {
    static let size = CGSize(width: 420, height: 460)

    @ObservedObject var model: PopupModel
    @ObservedObject var store: HistoryStore
    @ObservedObject var settings: AppSettings
    @FocusState private var searchFocused: Bool

    var body: some View {
        let results = model.results
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search clipboard history", text: $model.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .focused($searchFocused)
                if settings.paused {
                    Text("Paused")
                        .font(.caption).bold()
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.orange.opacity(0.25), in: Capsule())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            Divider()

            if results.isEmpty {
                VStack(spacing: 6) {
                    Spacer()
                    Image(systemName: store.items.isEmpty ? "clipboard" : "magnifyingglass")
                        .font(.system(size: 28)).foregroundStyle(.tertiary)
                    Text(store.items.isEmpty ? "Nothing copied yet" : "No matches")
                        .foregroundStyle(.secondary)
                    if store.items.isEmpty {
                        Text("Copy something with ⌘C and it will show up here.")
                            .font(.caption).foregroundStyle(.tertiary)
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 1) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                                RowView(item: item, index: index, selected: index == model.selection,
                                        imageURL: store.imageURL(for: item))
                                    .id(item.id)
                                    .onTapGesture { model.onChoose(item, false) }
                            }
                        }
                        .padding(6)
                    }
                    .onChange(of: model.selection) { _, new in
                        let list = model.results
                        if list.indices.contains(new) { proxy.scrollTo(list[new].id) }
                    }
                    .onChange(of: model.focusToken) { _, _ in
                        if let first = model.results.first { proxy.scrollTo(first.id, anchor: .top) }
                    }
                }
            }

            Divider()

            HStack(spacing: 14) {
                hint("↩", "Paste")
                hint("⌥↩", "Plain text")
                hint("⌘P", "Pin")
                hint("⌘⌫", "Delete")
                Spacer()
                Text("\(store.items.count) saved").foregroundStyle(.tertiary)
            }
            .font(.system(size: 11))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(VisualEffect())
        .onAppear { searchFocused = true }
        .onChange(of: model.focusToken) { _, _ in searchFocused = true }
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(key).foregroundStyle(.secondary)
            Text(label).foregroundStyle(.tertiary)
        }
    }
}

struct RowView: View {
    let item: ClipItem
    let index: Int
    let selected: Bool
    let imageURL: URL?

    private static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f
    }()

    var body: some View {
        HStack(spacing: 10) {
            icon.frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 13))
                    .lineLimit(2)
                    .truncationMode(.tail)
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .opacity(0.6)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            if item.pinned {
                Image(systemName: "pin.fill").font(.system(size: 10)).opacity(0.7)
            }
            if index < 9 {
                Text("⌘\(index + 1)")
                    .font(.system(size: 11, design: .monospaced))
                    .opacity(0.55)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(selected ? Color.white : Color.primary)
        .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        let seconds = Date().timeIntervalSince(item.date)
        let when = seconds < 60 ? "just now" : Self.relative.localizedString(for: item.date, relativeTo: Date())
        if let app = item.app, !app.isEmpty { return "\(app) · \(when)" }
        return when
    }

    @ViewBuilder private var icon: some View {
        switch item.kind {
        case .image:
            if let url = imageURL, let img = ThumbnailCache.image(for: url) {
                Image(nsImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
            } else {
                symbol("photo")
            }
        case .file:
            symbol("doc")
        case .text:
            symbol(item.isLink ? "link" : "text.alignleft")
        }
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 14))
            .frame(width: 30, height: 30)
            .background(Color.primary.opacity(selected ? 0.18 : 0.07), in: RoundedRectangle(cornerRadius: 6))
    }
}

/// Small in-memory cache of image thumbnails for the list.
enum ThumbnailCache {
    private static let cache = NSCache<NSURL, NSImage>()

    static func image(for url: URL) -> NSImage? {
        if let hit = cache.object(forKey: url as NSURL) { return hit }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 120,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let img = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        cache.setObject(img, forKey: url as NSURL)
        return img
    }
}
