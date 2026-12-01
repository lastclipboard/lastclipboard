import Foundation
import CryptoKit

enum ClipKind: String, Codable {
    case text, image, file
}

struct ClipItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: ClipKind
    /// Text content. For files: paths joined by new lines. Empty for images.
    var text: String
    var rtf: Data?
    var html: Data?
    /// File name inside the images folder (images only).
    var imageFile: String?
    var imageSize: String?
    var date: Date
    var pinned = false
    /// Name of the app the item was copied from.
    var app: String?
    var hash: String

    var isLink: Bool {
        guard kind == .text else { return false }
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.hasPrefix("http://") || t.hasPrefix("https://") else { return false }
        return t.rangeOfCharacter(from: .whitespacesAndNewlines) == nil
    }

    /// One-line title for the list.
    var title: String {
        switch kind {
        case .image:
            return imageSize.map { "Image \($0)" } ?? "Image"
        case .file:
            let names = text.split(separator: "\n").map { URL(fileURLWithPath: String($0)).lastPathComponent }
            return names.joined(separator: ", ")
        case .text:
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            let short = String(trimmed.prefix(300))
            return short.replacingOccurrences(of: "\n", with: " ⏎ ")
                .replacingOccurrences(of: "\t", with: " ")
        }
    }

    /// Text used for search.
    var searchText: String {
        switch kind {
        case .image: return "image " + (app ?? "")
        default: return text
        }
    }

    static func hash(kind: ClipKind, data: Data) -> String {
        var h = SHA256()
        h.update(data: Data(kind.rawValue.utf8))
        h.update(data: data)
        return h.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
