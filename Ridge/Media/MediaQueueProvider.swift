import AppKit
import Foundation

/// 播放队列条目（胶囊态列表面板）。
struct MediaQueueItem: Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
    let index: Int
}

/// 哪些宿主能拉到「可展示的歌单/队列」。
/// MediaRemote 只有当前曲 + 队列下标/总数，**没有**曲目列表。
enum MediaQueueProvider {
    /// 目前仅 Apple Music 可用 AppleScript 读 `current playlist`。
    static func canProvideQueue(bundleIdentifier: String?) -> Bool {
        guard let id = bundleIdentifier?.lowercased(), !id.isEmpty else { return false }
        return id == "com.apple.music" || id == "com.apple.itunes"
    }

    /// 异步拉取队列；失败返回空（调用方应隐藏按钮或收起面板）。
    static func fetchQueue(bundleIdentifier: String?) async -> [MediaQueueItem] {
        guard canProvideQueue(bundleIdentifier: bundleIdentifier) else { return [] }
        return await Task.detached(priority: .userInitiated) {
            fetchAppleMusicPlaylist()
        }.value
    }

    /// 播放列表中第 `index`（1-based AppleScript）首歌。
    static func playQueueItem(index: Int, bundleIdentifier: String?) {
        guard canProvideQueue(bundleIdentifier: bundleIdentifier), index >= 1 else { return }
        AppLog.info("Media", "播放列表选曲", ["index": index])
        let script = """
        tell application "Music"
          try
            if (count of tracks of current playlist) >= \(index) then
              play track \(index) of current playlist
            end if
          end try
        end tell
        """
        runAppleScript(script)
    }

    // MARK: - Apple Music

    private static func fetchAppleMusicPlaylist() -> [MediaQueueItem] {
        let script = """
        tell application "Music"
          set outLines to {}
          try
            if not (exists current playlist) then return ""
            set idx to 0
            repeat with t in tracks of current playlist
              set idx to idx + 1
              if idx > 40 then exit repeat
              set tName to name of t
              set tArtist to ""
              try
                set tArtist to artist of t
              end try
              set end of outLines to ((idx as text) & "\t" & tName & "\t" & tArtist)
            end repeat
          end try
          set AppleScript's text item delimiters to linefeed
          set joined to outLines as text
          set AppleScript's text item delimiters to ""
          return joined
        end tell
        """
        guard let raw = runAppleScript(script), !raw.isEmpty else {
            AppLog.debug("Media", "Apple Music 播放列表为空或不可读")
            return []
        }
        var items: [MediaQueueItem] = []
        for line in raw.split(separator: "\n", omittingEmptySubsequences: true) {
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 2, let index = Int(parts[0]) else { continue }
            let title = parts[1]
            let artist = parts.count > 2 ? parts[2] : ""
            items.append(
                MediaQueueItem(
                    id: "music-\(index)-\(title)",
                    title: title,
                    artist: artist,
                    index: index
                )
            )
        }
        AppLog.info("Media", "已读取 Apple Music 播放列表", ["count": items.count])
        return items
    }

    @discardableResult
    private static func runAppleScript(_ source: String) -> String? {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: source) else { return nil }
        let result = script.executeAndReturnError(&error)
        if let error {
            AppLog.warn("Media", "AppleScript 失败", [
                "error": "\(error[NSAppleScript.errorMessage] ?? error)"
            ])
            return nil
        }
        return result.stringValue
    }
}
