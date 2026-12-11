import AppKit
import SwiftUI

/// 剪贴板搜索：AppKit 字段热区严格钳在宿主 bounds 内。
/// SwiftUI `TextField` 在浮层 NSPanel 上常把可点区域扩到宿主外。
struct ShelfClipboardSearchField: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String
    /// `true` = 深色字（浅底）；底栏玻璃态用默认 `false`（近白字）。
    var lightChrome: Bool = false

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> ShelfClipboardSearchHost {
        let host = ShelfClipboardSearchHost()
        host.applyChrome(light: lightChrome)
        host.searchField.placeholderAttributedString = Self.placeholderAttrs(placeholder, light: lightChrome)
        host.searchField.stringValue = text
        host.searchField.delegate = context.coordinator
        context.coordinator.field = host.searchField
        return host
    }

    func updateNSView(_ host: ShelfClipboardSearchHost, context: Context) {
        context.coordinator.parent = self
        host.applyChrome(light: lightChrome)
        if host.searchField.stringValue != text {
            host.searchField.stringValue = text
        }
        host.searchField.placeholderAttributedString = Self.placeholderAttrs(placeholder, light: lightChrome)
    }

    private static func placeholderAttrs(_ text: String, light: Bool) -> NSAttributedString {
        NSAttributedString(
            string: text,
            attributes: [
                .foregroundColor: light
                    ? NSColor.black.withAlphaComponent(0.35)
                    : NSColor.white.withAlphaComponent(0.35),
                .font: NSFont.systemFont(ofSize: 10)
            ]
        )
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: ShelfClipboardSearchField
        weak var field: NSTextField?

        init(_ parent: ShelfClipboardSearchField) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            let value = (obj.object as? NSTextField)?.stringValue ?? ""
            if parent.text != value {
                parent.text = value
            }
        }

        func controlTextDidBeginEditing(_ obj: Notification) {
            AppLog.info("Clipboard", "搜索框已获焦")
        }
    }
}

/// 宿主自己做 hitTest 钳制；内部字段不得超出 bounds 抢点击。
final class ShelfClipboardSearchHost: NSView {
    let searchField: NSTextField = {
        let field = NSTextField(string: "")
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 10)
        field.textColor = NSColor.white.withAlphaComponent(0.88)
        field.backgroundColor = .clear
        field.lineBreakMode = .byClipping
        field.cell?.wraps = false
        field.cell?.isScrollable = true
        field.cell?.usesSingleLineMode = true
        field.isEditable = true
        field.isSelectable = true
        return field
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        addSubview(searchField)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            searchField.leadingAnchor.constraint(equalTo: leadingAnchor),
            searchField.trailingAnchor.constraint(equalTo: trailingAnchor),
            searchField.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    func applyChrome(light: Bool) {
        searchField.textColor = light
            ? NSColor.black.withAlphaComponent(0.88)
            : NSColor.white.withAlphaComponent(0.88)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: 16)
    }

    override var acceptsFirstResponder: Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        // 点击钳在宿主内，避免字段热区外溢盖住右侧工具按钮。
        guard !isHidden, alphaValue > 0.01, bounds.contains(point) else { return nil }
        return searchField
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        // 屏底弹层是 nonactivatingPanel：点搜索须主动升 key，否则无法打字。
        if let window, !window.isKeyWindow {
            window.makeKeyAndOrderFront(nil)
            AppLog.debug("Clipboard", "搜索框点击，弹层升 key")
        }
        window?.makeFirstResponder(searchField)
        searchField.mouseDown(with: event)
    }
}
