import Foundation

/// 截屏模式（PRODUCT §5.5.1）：短=单帧；长=自动滚动拼接。交互（悬停吸窗 / 全屏 / 拖拽框选）相同。
enum ScreenshotMode: String, Equatable, CaseIterable {
    case short
    case long

    static let `default`: ScreenshotMode = .short

    /// 岛上 / 选区层切换快捷键：Tab（keyCode 48）。
    static let toggleKeyCode: UInt16 = 48

    func toggled() -> ScreenshotMode {
        self == .short ? .long : .short
    }
}
