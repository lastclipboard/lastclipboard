import SwiftUI
import AppKit

/// The About window: app name, version, and who made it.
struct AboutView: View {
    private static let version =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 96, height: 96)
            Text("LastClipboard")
                .font(.system(size: 24, weight: .bold))
                .padding(.top, 8)
            Text("Version \(Self.version)")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 9).padding(.vertical, 3)
                .background(Color.primary.opacity(0.07), in: Capsule())
                .padding(.top, 6)
            Text("Free and open source.\nYour clipboard history never leaves this Mac.")
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)

            VStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text("Developed by").font(.system(size: 11)).foregroundStyle(.secondary)
                    Text("Amrita Chandra Das").font(.system(size: 15, weight: .semibold))
                    Text("Video editing, Mac apps, web tools and Telegram bots")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 8) {
                    linkButton("amrita.bd", "person.crop.circle.fill", "https://amrita.bd")
                    linkButton("VideoCutStudio", "play.rectangle.fill", "https://videocutstudio.com")
                    linkButton("GitHub", "chevron.left.forwardslash.chevron.right",
                               "https://github.com/lastclipboard/lastclipboard")
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.06)))
            .padding(.top, 18)

            Text("© 2026 Amrita Chandra Das · MIT license")
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
                .padding(.top, 12)
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .frame(width: 410)
        .background(VisualEffect().ignoresSafeArea())
    }

    private func linkButton(_ title: String, _ symbol: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 10.5, weight: .semibold))
                Text(title).font(.system(size: 11.5, weight: .medium))
            }
            .fixedSize()
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .foregroundStyle(Color.accentColor)
            .background(Color.accentColor.opacity(0.13), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
