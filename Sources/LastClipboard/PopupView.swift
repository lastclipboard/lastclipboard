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
        v.material = .menu
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

/// A small rounded "key" label, used for shortcut hints.
struct KeyCap: View {
    let text: String
    var onAccent = false

    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .foregroundStyle(.secondary)
            .background(Color.primary.opacity(onAccent ? 0.12 : 0.07), in: RoundedRectangle(cornerRadius: 5))
    }
}

struct PopupView: View {
    static let size = CGSize(width: 440, height: 500)

    @ObservedObject var model: PopupModel
    @ObservedObject var store: HistoryStore
    @ObservedObject var settings: AppSettings
    @FocusState private var searchFocused: Bool

    var body: some View {
        let results = model.results
        let hasPinned = results.contains { $0.pinned }
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.secondary)
                TextField("Search clipboard history", text: $model.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17))
                    .focused($searchFocused)
                if settings.paused {
                    Text("Paused")
                        .font(.caption).bold()
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Color.orange.opacity(0.25), in: Capsule())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            Divider().opacity(0.6)

            if results.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: store.items.isEmpty ? "clipboard" : "magnifyingglass")
                        .font(.system(size: 30, weight: .light)).foregroundStyle(.tertiary)
                    Text(store.items.isEmpty ? "Nothing copied yet" : "No matches")
                        .font(.system(size: 14, weight: .medium))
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
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                                if hasPinned, index == 0 || results[index - 1].pinned != item.pinned {
                                    sectionTitle(item.pinned ? "Pinned" : "Recent")
                                }
                                RowView(item: item, index: index, selected: index == model.selection,
                                        imageURL: store.imageURL(for: item))
                                    .id(item.id)
                                    .onTapGesture { model.onChoose(item, false) }
                            }
                        }
                        .padding(8)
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

            Divider().opacity(0.6)

            HStack(spacing: 12) {
                hint("↩", "Paste")
                hint("⌥↩", "Plain text")
                hint("⌘P", "Pin")
                hint("⌘⌫", "Delete")
                Spacer()
                Text(store.items.count == 1 ? "1 item" : "\(store.items.count) items")
                    .foregroundStyle(.tertiary)
            }
            .font(.system(size: 11))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Color.primary.opacity(0.03))
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(VisualEffect())
        .onAppear { searchFocused = true }
        .onChange(of: model.focusToken) { _, _ in searchFocused = true }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .kerning(0.6)
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 10)
            .padding(.top, 6)
            .padding(.bottom, 2)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 5) {
            KeyCap(text: key)
            Text(label).foregroundStyle(.secondary)
        }
    }
}

struct RowView: View {
    let item: ClipItem
    let index: Int
    let selected: Bool
    let imageURL: URL?
    @State private var hovered = false

    private static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f
    }()

    var body: some View {
        HStack(spacing: 11) {
            icon.frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 13.5, weight: selected ? .medium : .regular))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            if item.pinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.orange)
                    .rotationEffect(.degrees(45))
            }
            if index < 9 {
                KeyCap(text: "⌘\(index + 1)", onAccent: selected)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
    }

    private var background: Color {
        if selected { return Color.accentColor.opacity(0.22) }
        return hovered ? Color.primary.opacity(0.05) : Color.clear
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
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else {
                symbol("photo", .purple)
            }
        case .file:
            symbol("doc.fill", .orange)
        case .text:
            if item.isLink { symbol("link", .blue) } else { symbol("text.alignleft", .gray) }
        }
    }

    /// A soft coloured tile with the icon for this kind of item.
    private func symbol(_ name: String, _ tint: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 34, height: 34)
            .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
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
