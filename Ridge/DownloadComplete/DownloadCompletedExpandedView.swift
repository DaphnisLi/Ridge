import AppKit
import SwiftUI

/// 下载完成**展开态大面板**（PRODUCT §5.16）：
/// 左文件缩略图（圆角方）· 中粗体白文件名 + 灰「大小 · 文件夹」· 右白色对勾圆环。
/// 程序展开，不依赖悬停；整面板可点＝按设置打开（默认 App / Finder 选中）。
struct DownloadCompletedExpandedView: View {
    let item: DownloadCompleteItem
    var onTap: (() -> Void)? = nil

    @State private var thumbnail: NSImage?

    private var fileURL: URL { URL(fileURLWithPath: item.path) }

    /// 成品字节数；拿不到时不展示大小，只留文件夹名。
    private var sizeText: String? {
        guard let bytes = item.totalBytes ?? item.bytesReceived, bytes > 0 else { return nil }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    private var folderName: String {
        let name = fileURL.deletingLastPathComponent().lastPathComponent
        return name.isEmpty ? "Downloads" : name
    }

    private var subtitle: String {
        [sizeText, folderName].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 14) {
            thumbnailView

            VStack(alignment: .leading, spacing: 2) {
                Text(item.fileName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(subtitle)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .lineLimit(1)
            }

            Spacer(minLength: 16)

            checkRing
        }
        .frame(minWidth: IslandChrome.expandedNoticeMinContentWidth)
        .frame(height: IslandChrome.expandedNoticeContentHeight)
        .contentShape(Rectangle())
        .onTapGesture(perform: performTap)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.fileName)，\(subtitle)")
        .accessibilityHint(L10n.DownloadComplete.tapHint)
        .accessibilityAddTraits(.isButton)
        .onAppear(perform: loadThumbnail)
    }

    private var thumbnailView: some View {
        Group {
            if let thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "doc.fill")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.85))
            }
        }
        .frame(width: 44, height: 44)
        .background(Color.white.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
    }

    private var checkRing: some View {
        ZStack {
            Circle()
                .stroke(Color.white, lineWidth: 2.5)
                .frame(width: 40, height: 40)
            Image(systemName: "checkmark")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.white)
        }
        .frame(width: 46, height: 46)
        .accessibilityHidden(true)
    }

    private func performTap() {
        if let onTap {
            onTap()
        } else {
            _ = DownloadCompleteSession.shared.handleClick()
        }
    }

    /// 设置 / 测试台样张：假数据完成面板，点击不触发真会话。
    static func previewSample(fileName: String = "Report.pdf") -> some View {
        DownloadCompletedExpandedView(
            item: DownloadCompleteItem(
                path: NSTemporaryDirectory() + fileName,
                fileName: fileName,
                phase: .completed,
                bytesReceived: 1_048_576,
                totalBytes: 1_048_576
            ),
            onTap: {}
        )
    }

    private func loadThumbnail() {
        guard FileManager.default.fileExists(atPath: item.path) else {
            AppLog.debug("Download", "完成面板缩略图跳过：文件不存在", ["path": item.path])
            return
        }
        let icon = NSWorkspace.shared.icon(forFile: item.path)
        icon.size = NSSize(width: 44, height: 44)
        thumbnail = icon
        AppLog.debug("Download", "完成面板缩略图已载入", [
            "name": item.fileName,
            "size": sizeText ?? "",
            "folder": folderName
        ])
    }
}
