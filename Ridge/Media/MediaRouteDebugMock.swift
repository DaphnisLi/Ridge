import CoreAudio
import Foundation

/// 媒体路由列表调试假数据（5 台：露 3 行可滚）。验收完把 `enabled` 改回 `false`。
enum MediaRouteDebugMock {
    static let enabled = false

    static var devices: [SoundOutputDevice] {[
        SoundOutputDevice(
            objectID: 901,
            uid: "media.mock.speakers",
            name: L10n.Sound.previewDeviceSpeakers,
            transport: kAudioDeviceTransportTypeBuiltIn,
            batteryPercent: nil,
            isDefault: true
        ),
        SoundOutputDevice(
            objectID: 902,
            uid: "media.mock.airpods",
            name: L10n.Sound.previewDeviceAirPods,
            transport: kAudioDeviceTransportTypeBluetooth,
            batteryPercent: 78,
            isDefault: false
        ),
        SoundOutputDevice(
            objectID: 903,
            uid: "media.mock.homepod",
            name: "HomePod mini",
            transport: kAudioDeviceTransportTypeAirPlay,
            batteryPercent: nil,
            isDefault: false
        ),
        SoundOutputDevice(
            objectID: 904,
            uid: "media.mock.display",
            name: "Studio Display",
            transport: kAudioDeviceTransportTypeDisplayPort,
            batteryPercent: nil,
            isDefault: false
        ),
        SoundOutputDevice(
            objectID: 905,
            uid: "media.mock.usb",
            name: "USB Audio DAC",
            transport: kAudioDeviceTransportTypeUSB,
            batteryPercent: nil,
            isDefault: false
        )
    ]}
}
