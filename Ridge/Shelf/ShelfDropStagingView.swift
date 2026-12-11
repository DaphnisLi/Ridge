import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// 隔空传送投放面：拖文件靠近刘海时临时上岛（PRODUCT §5.17）。
/// 岛壳已画音乐同款玻璃底；本视图不再叠深色罩，只放一舱投放区。
struct ShelfDropStagingView: View {
    var highlighted: Bool = false
    /// 整岛拖入态（磁吸）。
    var fillsIsland: Bool = false

    @State private var airDropZoneTargeted = false

    private let airDropAccent = Color(red: 0.20, green: 0.78, blue: 0.90)

    var body: some View {
        Group {
            if fillsIsland {
                airDropOnlyBody
            } else {
                // 底栏已无货架空态；保留占位以免旧调用崩。
                Color.clear.frame(width: 1, height: 1)
            }
        }
        .animation(.easeOut(duration: 0.18), value: highlighted || fillsIsland)
        .animation(.easeOut(duration: 0.12), value: airDropZoneTargeted)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.Shelf.dropAirDropHint)
        .accessibilityHint(L10n.Shelf.dropAirDropDetail)
    }

    // MARK: - 整岛：仅隔空传送

    private var airDropOnlyBody: some View {
        dropZone(
            title: L10n.Shelf.dropAirDropHint,
            detail: L10n.Shelf.dropAirDropDetail,
            symbol: "dot.radiowaves.left.and.right",
            tint: airDropAccent,
            targeted: airDropZoneTargeted
        )
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDrop(of: [.fileURL], isTargeted: $airDropZoneTargeted) { providers in
            AppLog.info("Shelf", "隔空传送舱接收拖入", ["providers": providers.count])
            return Self.ingestAirDrop(providers: providers)
        }
        .onChange(of: airDropZoneTargeted) { _, targeted in
            if targeted {
                IslandController.shared?.setShelfDropTargeted(true)
            }
        }
    }

    private func dropZone(
        title: String,
        detail: String,
        symbol: String,
        tint: Color,
        targeted: Bool
    ) -> some View {
        VStack(spacing: 12) {
            BobbingBadge(amplitude: targeted ? 3.2 : 2.4, period: targeted ? 0.85 : 1.1) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(tint)
                        .shadow(color: tint.opacity(targeted ? 0.65 : 0.45), radius: targeted ? 14 : 10, y: 3)

                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 48, height: 48)
            }

            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(targeted ? 0.92 : 0.70))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(targeted ? 0.14 : 0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(tint.opacity(targeted ? 0.95 : 0.55), lineWidth: targeted ? 2 : 1.4)
                )
        )
        .scaleEffect(targeted ? 1.02 : 1.0)
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - AirDrop 发送

    /// 解析拖入文件并唤起系统隔空传送。
    static func ingestAirDrop(providers: [NSItemProvider]) -> Bool {
        var claimed = false
        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()

        for provider in providers {
            let typeID: String?
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                typeID = UTType.fileURL.identifier
            } else if let first = provider.registeredTypeIdentifiers.first {
                typeID = first
            } else {
                typeID = nil
            }
            guard let typeID else { continue }
            claimed = true
            group.enter()
            provider.loadItem(forTypeIdentifier: typeID, options: nil) { item, error in
                defer { group.leave() }
                if let error {
                    AppLog.warn("Shelf", "隔空传送：读取拖入文件失败", [
                        "error": error.localizedDescription
                    ])
                    return
                }
                var url: URL?
                if let data = item as? Data {
                    url = URL(dataRepresentation: data, relativeTo: nil)
                } else if let value = item as? URL {
                    url = value
                } else if let value = item as? NSURL {
                    url = value as URL
                }
                guard let resolved = url?.standardizedFileURL else { return }
                lock.lock()
                urls.append(resolved)
                lock.unlock()
            }
        }

        group.notify(queue: .main) {
            ShelfDropSession.shared.endAfterDrop(reason: "airDropComplete", markCompleted: true)
            IslandController.shared?.noteShelfDropFinished(reason: "airDropComplete")
            guard !urls.isEmpty else {
                AppLog.warn("Shelf", "隔空传送：无有效文件 URL")
                return
            }
            guard let service = NSSharingService(named: .sendViaAirDrop) else {
                AppLog.warn("Shelf", "隔空传送：系统服务不可用", ["urls": urls.count])
                return
            }
            guard service.canPerform(withItems: urls) else {
                AppLog.warn("Shelf", "隔空传送：当前项目不可发送", ["urls": urls.count])
                return
            }
            if NSApp.activationPolicy() != .regular {
                NSApp.setActivationPolicy(.regular)
            }
            NSApp.activate(ignoringOtherApps: true)
            AppLog.warn("Shelf", "隔空传送：唤起系统面板", ["urls": urls.count])
            service.perform(withItems: urls)
        }
        return claimed
    }
}

/// 整块徽章上下轻浮。
private struct BobbingBadge<Content: View>: View {
    var amplitude: CGFloat = 2.5
    var period: Double = 2.0
    @ViewBuilder var content: () -> Content

    @State private var bobbing = false

    var body: some View {
        content()
            .offset(y: bobbing ? amplitude : -amplitude)
            .onAppear {
                withAnimation(.easeInOut(duration: period).repeatForever(autoreverses: true)) {
                    bobbing = true
                }
            }
    }
}
