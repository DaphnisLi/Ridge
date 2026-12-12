import AppKit
import SwiftUI

/// 剪贴板搜索：`NSTextField` + 岛上同款获焦（`IslandInteractionFocus.prepare`）。
/// 编辑时把弹层临时降到 `statusBar`（仍高于坞），避免 `popUpMenu` 挡输入法/击键。
/// 容器铺满 SwiftUI 给定框，整块可点聚焦（禁只中线一条文字热区）。
struct ShelfClipboardSearchField: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String
    /// `true` = 深色字（浅底）；底栏玻璃态用默认 `false`（近白字）。
    var lightChrome: Bool = false
    /// 为左侧放大镜等装饰让出的文字区左内缩（点按仍命中整容器）。
    var leadingInset: CGFloat = 0
    /// 为右侧清除钮让出的文字区右内缩。
    var trailingInset: CGFloat = 0

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> ShelfClipboardSearchContainer {
        let container = ShelfClipboardSearchContainer()
        let field = container.field
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 10)
        field.delegate = context.coordinator
        field.maximumNumberOfLines = 1
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.refusesFirstResponder = false
        field.isEditable = true
        field.isSelectable = true
        field.placeholderString = placeholder
        field.applyChrome(light: lightChrome)
        container.leadingInset = leadingInset
        container.trailingInset = trailingInset
        context.coordinator.field = field
        return container
    }

    func updateNSView(_ container: ShelfClipboardSearchContainer, context: Context) {
        context.coordinator.parent = self
        let field = container.field
        context.coordinator.field = field
        container.leadingInset = leadingInset
        container.trailingInset = trailingInset
        field.applyChrome(light: lightChrome)
        if field.placeholderString != placeholder {
            field.placeholderString = placeholder
        }
        // 编辑中（含中文组字）禁止回写，否则掐 field editor / IME。
        if field.currentEditor() == nil, field.stringValue != text {
            field.stringValue = text
        }
        container.needsLayout = true
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: ShelfClipboardSearchField
        weak var field: ShelfClipboardSearchTextField?

        init(_ parent: ShelfClipboardSearchField) {
            self.parent = parent
        }

        func controlTextDidBeginEditing(_ obj: Notification) {
            guard let field = obj.object as? ShelfClipboardSearchTextField else { return }
            ShelfClipboardSearchFocus.enterEditing(window: field.window)
            IslandInteractionFocus.prepare(window: field.window, reason: "clipboardSearch.begin")
            let editor = field.currentEditor() as? NSTextView
            AppLog.warn("Clipboard", "搜索框已获焦", [
                "isKey": field.window?.isKeyWindow ?? false,
                "editor": editor != nil,
                "editorInputContext": editor?.inputContext != nil,
                "fieldInputContext": field.inputContext != nil,
                "level": field.window?.level.rawValue ?? -1
            ])
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            guard let field = obj.object as? ShelfClipboardSearchTextField else { return }
            parent.text = field.stringValue
            ShelfClipboardSearchFocus.leaveEditing(window: field.window)
            AppLog.warn("Clipboard", "搜索框结束编辑", [
                "len": field.stringValue.count,
                "level": field.window?.level.rawValue ?? -1
            ])
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? ShelfClipboardSearchTextField else { return }
            // 组字期 field.stringValue 可能仍是旧串；以 editor 为准，有 marked 则不推绑定。
            if let editor = field.currentEditor() as? NSTextView, editor.hasMarkedText() {
                return
            }
            let value = field.stringValue
            if parent.text != value {
                parent.text = value
            }
        }
    }
}

/// 铺满 SwiftUI 框；命中任意空白都交给内部 `NSTextField`（整行搜索玻璃可点）。
final class ShelfClipboardSearchContainer: NSView {
    let field = ShelfClipboardSearchTextField(frame: .zero)
    var leadingInset: CGFloat = 0 {
        didSet { if oldValue != leadingInset { needsLayout = true } }
    }
    var trailingInset: CGFloat = 0 {
        didSet { if oldValue != trailingInset { needsLayout = true } }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        addSubview(field)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }

    override func layout() {
        super.layout()
        let lead = max(0, leadingInset)
        let trail = max(0, trailingInset)
        let width = max(0, bounds.width - lead - trail)
        field.frame = NSRect(x: lead, y: 0, width: width, height: bounds.height)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard !isHiddenOrHasHiddenAncestor, bounds.contains(point) else { return nil }
        return self
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .iBeam)
    }

    override func cursorUpdate(with event: NSEvent) {
        NSCursor.iBeam.set()
    }

    override func mouseDown(with event: NSEvent) {
        AppLog.debug("Clipboard", "搜索容器命中", [
            "w": Int(bounds.width),
            "h": Int(bounds.height)
        ])
        field.mouseDown(with: event)
    }
}

/// 编辑期临时降窗级：屏底 `popUpMenu` 常挡 IME，须降到 `statusBar`。
/// 二级面板本身已是 `statusBar`：须记住并恢复原级，禁止结束编辑时误抬到 `popUpMenu`（玻璃外观会跳变）。
enum ShelfClipboardSearchFocus {
    private static var isEditing = false
    private static var levelBeforeEditing: NSWindow.Level?

    static func enterEditing(window: NSWindow?) {
        guard !isEditing else { return }
        isEditing = true
        guard let window else { return }
        levelBeforeEditing = window.level
        // 仅当高于 statusBar（如屏底 popUpMenu）才降级；二级玻璃面板保持原级。
        if window.level.rawValue > NSWindow.Level.statusBar.rawValue {
            window.level = .statusBar
        }
        AppLog.warn("Clipboard", "搜索编辑降窗级", [
            "from": levelBeforeEditing?.rawValue ?? -1,
            "to": window.level.rawValue,
            "isKey": window.isKeyWindow
        ])
    }

    static func leaveEditing(window: NSWindow?) {
        guard isEditing else { return }
        isEditing = false
        guard let window else { return }
        if let previous = levelBeforeEditing {
            window.level = previous
        }
        levelBeforeEditing = nil
        AppLog.warn("Clipboard", "搜索结束恢复窗级", [
            "level": window.level.rawValue
        ])
    }

    /// 关弹层时复位编辑旗标；窗级恢复进入编辑前的值（禁写死 popUpMenu）。
    static func resetIfNeeded(window: NSWindow?) {
        defer {
            isEditing = false
            levelBeforeEditing = nil
        }
        guard let window, let previous = levelBeforeEditing else { return }
        if window.level != previous {
            window.level = previous
            AppLog.debug("Clipboard", "关层复位窗级", ["level": previous.rawValue])
        }
    }
}

/// 单行搜索：首击即 prepare + firstResponder（对齐 `FocusTimerIslandTextField`）。
final class ShelfClipboardSearchTextField: NSTextField {
    private var lightChrome = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        installCenteredCell()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func installCenteredCell() {
        let centered = ShelfClipboardSearchTextFieldCell(textCell: stringValue)
        centered.isScrollable = true
        centered.wraps = false
        centered.isEditable = true
        centered.isSelectable = true
        centered.isBordered = false
        centered.isBezeled = false
        centered.drawsBackground = false
        cell = centered
    }

    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .iBeam)
    }

    override func cursorUpdate(with event: NSEvent) {
        NSCursor.iBeam.set()
    }

    override func becomeFirstResponder() -> Bool {
        let ok = super.becomeFirstResponder()
        if ok {
            applyCaretColor()
            if let editor = currentEditor() as? NSTextView {
                editor.insertionPointColor = insertionPointColorForChrome()
                let end = (stringValue as NSString).length
                editor.setSelectedRange(NSRange(location: end, length: 0))
            }
        }
        return ok
    }

    override func mouseDown(with event: NSEvent) {
        ShelfClipboardSearchFocus.enterEditing(window: window)
        IslandInteractionFocus.prepare(window: window, reason: "clipboardSearch.mouseDown")
        let became = window?.makeFirstResponder(self) ?? false
        AppLog.warn("Clipboard", "搜索框请求获焦", [
            "reason": "mouseDown",
            "ok": became,
            "isKey": window?.isKeyWindow ?? false,
            "appActive": NSApp.isActive,
            "policy": NSApp.activationPolicy() == .regular ? "regular" : "other",
            "first": window?.firstResponder.map { String(describing: type(of: $0)) } ?? "nil",
            "hasEditor": currentEditor() != nil,
            "editorInputContext": (currentEditor() as? NSTextView)?.inputContext != nil,
            "level": window?.level.rawValue ?? -1
        ])
        applyCaretColor()
        super.mouseDown(with: event)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let fr = self.window?.firstResponder
            if fr !== self, fr !== self.currentEditor() {
                IslandInteractionFocus.prepare(window: self.window, reason: "clipboardSearch.retry")
                _ = self.window?.makeFirstResponder(self)
            }
            self.applyCaretColor()
            if let editor = self.currentEditor() as? NSTextView {
                editor.inputContext?.activate()
                let end = (self.stringValue as NSString).length
                editor.setSelectedRange(NSRange(location: end, length: 0))
                AppLog.warn("Clipboard", "搜索框异步补聚焦", [
                    "isKey": self.window?.isKeyWindow ?? false,
                    "editorInputContext": editor.inputContext != nil,
                    "level": self.window?.level.rawValue ?? -1
                ])
            }
        }
    }

    func applyChrome(light: Bool) {
        lightChrome = light
        textColor = light
            ? NSColor.black.withAlphaComponent(0.88)
            : NSColor.white.withAlphaComponent(0.88)
        applyCaretColor()
        let placeholderColor = light
            ? NSColor.black.withAlphaComponent(0.35)
            : NSColor.white.withAlphaComponent(0.35)
        if let raw = placeholderString, !raw.isEmpty {
            placeholderAttributedString = NSAttributedString(
                string: raw,
                attributes: [
                    .foregroundColor: placeholderColor,
                    .font: font ?? .systemFont(ofSize: 10)
                ]
            )
        }
    }

    private func insertionPointColorForChrome() -> NSColor {
        lightChrome
            ? NSColor.black.withAlphaComponent(0.9)
            : NSColor.white.withAlphaComponent(0.9)
    }

    private func applyCaretColor() {
        if let editor = currentEditor() as? NSTextView {
            editor.insertionPointColor = insertionPointColorForChrome()
        }
    }
}

/// 行高被撑满时文字/插入点垂直居中（避免贴顶只剩中线可点的错觉）。
private final class ShelfClipboardSearchTextFieldCell: NSTextFieldCell {
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        let ideal = super.drawingRect(forBounds: rect)
        let textHeight = cellSize(forBounds: rect).height
        let delta = ideal.height - textHeight
        guard delta > 1 else { return ideal }
        return NSRect(
            x: ideal.origin.x,
            y: ideal.origin.y + floor(delta / 2),
            width: ideal.width,
            height: textHeight
        )
    }

    override func titleRect(forBounds rect: NSRect) -> NSRect {
        drawingRect(forBounds: rect)
    }

    override func edit(
        withFrame rect: NSRect,
        in controlView: NSView,
        editor textObj: NSText,
        delegate: Any?,
        event: NSEvent?
    ) {
        super.edit(
            withFrame: drawingRect(forBounds: rect),
            in: controlView,
            editor: textObj,
            delegate: delegate,
            event: event
        )
    }

    override func select(
        withFrame rect: NSRect,
        in controlView: NSView,
        editor textObj: NSText,
        delegate: Any?,
        start selStart: Int,
        length selLength: Int
    ) {
        super.select(
            withFrame: drawingRect(forBounds: rect),
            in: controlView,
            editor: textObj,
            delegate: delegate,
            start: selStart,
            length: selLength
        )
    }
}
