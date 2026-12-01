import SwiftUI

/// 下圆角半径解析：设置值须经面板半高/半宽钳制；设置页迷你预览高度须能区分最大预设。
enum IslandBottomRadiusPolicy {
    /// 设置滑条 / 预设上限（与 `IslandSettingsPane` 一致）。
    static let settingsMaxRadius: CGFloat = 32
    /// 控制台展开稿面：不低于此值（与 `IslandContentView.appliedBottomRadius` 一致）。
    static let controlDeckFloor: CGFloat = 26
    /// 与「预设主题」色块黑岛同高（`IslandThemeSwatch`）；勿各写一套。
    static let settingsIslandSwatchHeight: CGFloat = 40
    /// 设置「下圆角」迷你预览高度：跟主题色块一致。半高 20，预设 24 / 滑条 32 会被钳到 20（仍须区分 8 与 18）。
    static var settingsGeometryPreviewHeight: CGFloat { settingsIslandSwatchHeight }
    static let settingsGeometryPreviewWidth: CGFloat = 170

    /// 按面板尺寸钳制下圆角（路径算法同 `IslandPanelShape`）。
    static func clamped(preferred: CGFloat, panelWidth: CGFloat, panelHeight: CGFloat) -> CGFloat {
        min(max(0, preferred), panelHeight / 2, panelWidth / 2)
    }

    /// 真岛应用半径：圆岛固定；控制台有下限；其余跟设置。
    static func applied(
        settingsRadius: CGFloat,
        isNotchRightOrb: Bool,
        isControlDeckPage: Bool,
        panelWidth: CGFloat,
        panelHeight: CGFloat
    ) -> CGFloat {
        if isNotchRightOrb {
            return IslandChrome.notchRightOrbDiameter / 2
        }
        let preferred = isControlDeckPage
            ? max(settingsRadius, controlDeckFloor)
            : settingsRadius
        return clamped(preferred: preferred, panelWidth: panelWidth, panelHeight: panelHeight)
    }
}

/// 岛外壳轮廓：默认上直角、下圆角（贴顶融刘海）；`capsule` 给外接无刘海屏；`circle` 给刘海右侧微岛。
enum IslandOutlineStyle: String, Equatable {
    /// 贴顶直角，底边圆角（真岛 / tip / 常驻默认）。
    case panel
    /// 四角等弧度（外接胶囊态；设置预览样张亦可）。
    case capsule
    /// 正圆（「已复制」刘海右侧 Ø32 微岛）。
    case circle
    /// 左翼 flush：上直角，仅左下圆（贴刘海内侧直角）。
    case flushLeading
    /// 右翼 flush：上直角，仅右下圆。
    case flushTrailing
}

/// 上直角、下圆角（常驻面板）。
/// 不声明 `animatableData`：半径/尺寸变化时每帧按 `rect` 重算路径，避免 Shape 插值把下角拧成一小段。
struct IslandPanelShape: Shape {
    var bottomRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        guard w > 0.5, h > 0.5 else { return Path() }

        let r = min(max(0, bottomRadius), h / 2, w / 2)
        var path = Path()

        // 顶边左 → 右（直角贴顶）
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))

        if r < 0.5 {
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
            return path
        }

        // 右直边 → 右下四分之一圆（圆心在内侧，从东到南）
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )

        // 底边 → 左下四分之一圆（从南到西）
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )

        path.closeSubpath()
        return path
    }
}

/// 四角等弧度圆角矩形（瞬时提示 / 会议）：半径与原先面板下圆角同一套令牌。
/// 用手动画弧，保证 AppKit `CAShapeLayer` 与 SwiftUI clip 一致，避免 continuous roundedRect 转 cgPath 丢上角。
struct IslandCapsuleShape: Shape {
    var cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        guard w > 0.5, h > 0.5 else { return Path() }

        let r = min(max(0, cornerRadius), h / 2, w / 2)
        if r < 0.5 {
            return Path(rect)
        }

        var path = Path()
        // 顶边（左上弧终点 → 右上弧起点）
        path.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        // 右上
        path.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
            radius: r,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )
        // 右下
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )
        // 左下
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )
        // 左上
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.minY + r),
            radius: r,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// 正圆路径（微岛）；半径取短边一半，居中于 `rect`。
struct IslandCircleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        guard side > 0.5 else { return Path() }
        let origin = CGPoint(
            x: rect.midX - side / 2,
            y: rect.midY - side / 2
        )
        return Path(ellipseIn: CGRect(origin: origin, size: CGSize(width: side, height: side)))
    }
}

/// 单侧 flush 翼：上直角贴顶；外侧下角圆、贴刘海内侧直角。
struct IslandFlushWingOutlineShape: Shape {
    var side: IslandFlushWingStyle.Side
    var bottomRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = min(max(0, bottomRadius), rect.height / 2, rect.width / 2)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        switch side {
        case .leading:
            // 右直边（贴刘海）→ 底 → 左下圆
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            if r < 0.5 {
                path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            } else {
                path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
                path.addArc(
                    center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
                    radius: r,
                    startAngle: .degrees(90),
                    endAngle: .degrees(180),
                    clockwise: false
                )
            }
        case .trailing:
            // 右下圆 → 底 → 左直边（贴刘海）
            if r < 0.5 {
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            } else {
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
                path.addArc(
                    center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
                    radius: r,
                    startAngle: .degrees(0),
                    endAngle: .degrees(90),
                    clockwise: false
                )
            }
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

/// 按 `IslandOutlineStyle` 选择面板或四角等弧路径（SwiftUI clip / AppKit fill 共用）。
struct IslandOutlineShape: Shape {
    var style: IslandOutlineStyle
    var bottomRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        switch style {
        case .panel:
            return IslandPanelShape(bottomRadius: bottomRadius).path(in: rect)
        case .capsule:
            return IslandCapsuleShape(cornerRadius: bottomRadius).path(in: rect)
        case .circle:
            return IslandCircleShape().path(in: rect)
        case .flushLeading:
            return IslandFlushWingOutlineShape(
                side: .leading,
                bottomRadius: bottomRadius > 0.5 ? bottomRadius : IslandFlushWingStyle.outerBottomRadius
            ).path(in: rect)
        case .flushTrailing:
            return IslandFlushWingOutlineShape(
                side: .trailing,
                bottomRadius: bottomRadius > 0.5 ? bottomRadius : IslandFlushWingStyle.outerBottomRadius
            ).path(in: rect)
        }
    }
}

enum IslandOutlinePath {
    static func path(style: IslandOutlineStyle, bottomRadius: CGFloat, in rect: CGRect) -> Path {
        IslandOutlineShape(style: style, bottomRadius: bottomRadius).path(in: rect)
    }
}
