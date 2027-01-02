import SwiftUI
import Combine
import UIKit
import UserNotifications

// MARK: - Bảng màu giống app web

private enum WP {
    static let bg = Color(red: 0.020, green: 0.035, blue: 0.047)
    static let panelTop = Color(red: 0.055, green: 0.094, blue: 0.122)
    static let panelBottom = Color(red: 0.043, green: 0.075, blue: 0.098)
    static let panelBorder = Color(red: 0.086, green: 0.141, blue: 0.173)
    static let cardTop = Color(red: 0.055, green: 0.094, blue: 0.122)
    static let cardBottom = Color(red: 0.039, green: 0.071, blue: 0.090)
    static let inner = Color(red: 0.039, green: 0.071, blue: 0.094)
    static let text = Color(red: 0.910, green: 0.953, blue: 0.969)
    static let muted = Color(red: 0.482, green: 0.576, blue: 0.627)
    static let dim = Color(red: 0.435, green: 0.529, blue: 0.580)
    static let cyan = Color(red: 0.353, green: 0.843, blue: 0.910)
    static let orange = Color(red: 1.000, green: 0.604, blue: 0.302)
    static let green = Color(red: 0.294, green: 0.816, blue: 0.627)
    static let violet = Color(red: 0.725, green: 0.549, blue: 1.000)
    static let amber = Color(red: 1.000, green: 0.694, blue: 0.447)
    static let red = Color(red: 1.000, green: 0.353, blue: 0.302)
    static let track = Color(red: 0.071, green: 0.125, blue: 0.157)
}

// MARK: - Dữ liệu mô phỏng (giống app.js)

private enum WebMode: String, CaseIterable {
    case auto, perf, night

    var title: String {
        switch self {
        case .auto: return "Tự động"
        case .perf: return "Hiệu năng"
        case .night: return "Qua đêm"
        }
    }

    var symbol: String {
        switch self {
        case .auto: return "sun.max"
        case .perf: return "bolt.fill"
        case .night: return "moon.stars.fill"
        }
    }
}

private struct Profile {
    let proto: String
    let key: String
    let v: Double
    let a: Double
}

private struct ChargerPortSpec {
    let max: Double
    let nightA: Double
    let profiles: [Profile]
}

private struct WebDeviceSpec {
    let name: String
    let profiles: [Profile]
}

private let webChargers: [ChargerPortSpec] = [
    ChargerPortSpec(max: 100, nightA: 1.0, profiles: [
        Profile(proto: "PD 3.1", key: "pd31", v: 20, a: 5),
        Profile(proto: "PD 3.0", key: "pd30", v: 15, a: 3),
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 3),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3)
    ]),
    ChargerPortSpec(max: 65, nightA: 0.5, profiles: [
        Profile(proto: "Mi Turbo", key: "mi", v: 20, a: 3.25),
        Profile(proto: "Mi Turbo", key: "mi", v: 9, a: 3),
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 3),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3)
    ]),
    ChargerPortSpec(max: 30, nightA: 0.5, profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 15, a: 2),
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 2),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 2)
    ]),
    ChargerPortSpec(max: 22.5, nightA: 0.5, profiles: [
        Profile(proto: "QC 3.0", key: "qc", v: 9, a: 2),
        Profile(proto: "QC 3.0", key: "qc", v: 5, a: 2.4)
    ])
]

private let webDevices: [WebDeviceSpec] = [
    WebDeviceSpec(name: "MacBook Pro", profiles: [
        Profile(proto: "PD 3.1", key: "pd31", v: 20, a: 3.30),
        Profile(proto: "PD 3.0", key: "pd30", v: 15, a: 3.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 3.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3.00)
    ]),
    WebDeviceSpec(name: "iPad Pro", profiles: [
        Profile(proto: "PD 3.1", key: "pd31", v: 15, a: 2.33),
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 3.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3.00)
    ]),
    WebDeviceSpec(name: "Xiaomi 15", profiles: [
        Profile(proto: "Mi Turbo", key: "mi", v: 9, a: 2.60),
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 3.00),
        Profile(proto: "QC 3.0", key: "qc", v: 9, a: 2.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3.00)
    ]),
    WebDeviceSpec(name: "Samsung S25", profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 2.78),
        Profile(proto: "QC 3.0", key: "qc", v: 9, a: 2.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3.00)
    ]),
    WebDeviceSpec(name: "iPhone 16 Pro", profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 3.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3.00)
    ]),
    WebDeviceSpec(name: "iPhone 16", profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 9, a: 2.00),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 2.40)
    ]),
    WebDeviceSpec(name: "Nintendo Switch", profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 15, a: 1.60),
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 3.00)
    ]),
    WebDeviceSpec(name: "AirPods / Watch", profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 1.73)
    ]),
    WebDeviceSpec(name: "Quạt mini", profiles: [
        Profile(proto: "PD 3.0", key: "pd30", v: 5, a: 1.20)
    ]),
    WebDeviceSpec(name: "Pin dự phòng", profiles: [
        Profile(proto: "QC 3.0", key: "qc", v: 5, a: 1.48)
    ]),
    WebDeviceSpec(name: "Loa Bluetooth", profiles: [
        Profile(proto: "QC 3.0", key: "qc", v: 9, a: 1.50),
        Profile(proto: "QC 3.0", key: "qc", v: 5, a: 2.00)
    ]),
    WebDeviceSpec(name: "Tai nghe có dây", profiles: [
        Profile(proto: "QC 3.0", key: "qc", v: 5, a: 0.86)
    ])
]

private struct WebPortState {
    let id: Int
    let name: String
    let kind: String
    let tint: Color
    var on: Bool
    var deviceIdx: Int
    var detecting: Bool
    var timerOff: Int?
    var timerOn: Int?
}

private struct ResolvedPort: Identifiable {
    let id: Int
    let name: String
    let kind: String
    let tint: Color
    let max: Double
    let w: Double
    let v: Double
    let a: Double
    let proto: String
    let protoKey: String
    let deviceName: String
    let on: Bool
    let detecting: Bool
}

private struct Negotiated {
    let proto: String
    let key: String
    let v: Double
    let a: Double
    let w: Double
    let detecting: Bool
}

private func webClockMinutes() -> Int {
    let comps = Calendar.current.dateComponents([.hour, .minute], from: Date())
    return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
}

private func webClockText(_ minutes: Int) -> String {
    let value = ((minutes % 1440) + 1440) % 1440
    return String(format: "%02d:%02d", value / 60, value % 60)
}

private func webProtoKey(_ label: String?) -> String {
    guard let label else { return "scan" }
    let lower = label.lowercased()
    if lower.contains("pd") || lower.contains("pps") || lower.contains("ufcs") || lower.contains("5v") { return "pd30" }
    if lower.contains("qc") || lower.contains("afc") || lower.contains("fcp") || lower.contains("scp") || lower.contains("usb-a") { return "qc" }
    return "scan"
}

private func webProtoColor(_ key: String) -> Color {
    switch key {
    case "pd31": return WP.amber
    case "pd30": return WP.green
    case "mi", "qc": return WP.cyan
    default: return WP.muted
    }
}

private func webLoadColor(_ pct: Double) -> Color {
    let p = max(0, min(100, pct))
    let stops: [(Double, Double, Double, Double)] = [
        (0, 75, 208, 160),
        (35, 90, 215, 232),
        (70, 255, 179, 71),
        (100, 255, 90, 77)
    ]
    var first = stops[0]
    var second = stops[stops.count - 1]
    for index in 0..<(stops.count - 1) where p >= stops[index].0 && p <= stops[index + 1].0 {
        first = stops[index]
        second = stops[index + 1]
        break
    }
    let t = second.0 == first.0 ? 0 : (p - first.0) / (second.0 - first.0)
    return Color(red: (first.1 + (second.1 - first.1) * t) / 255,
                 green: (first.2 + (second.2 - first.2) * t) / 255,
                 blue: (first.3 + (second.3 - first.3) * t) / 255)
}

// MARK: - Model

@MainActor
private final class WebAppModel: ObservableObject {
    @Published var mode: WebMode = .auto
    @Published var ports: [WebPortState] = WebAppModel.makePorts()
    @Published var boost = true
    @Published var ai = true
    @Published var wakeMinutes = 6 * 60
    @Published var nowMinutes = webClockMinutes()
    @Published var nightEnded = false
    @Published var sceneChoice: UInt8 = 1
    @Published var overnightEnabled: Bool = UserDefaults.standard.bool(forKey: "cuktech.overnight.enabled")
    @Published var notificationsEnabled = false
    @Published var showHistory = false
    @Published var history: [Double] = WebAppModel.loadHistory()
    @Published var toastText: String?

    private var lastNightApplied: Int?
    private var lastPerfApplied: Int?
    private var lastStageLogged: Int?
    private var historyWrites = 0
    private var toastTask: Task<Void, Never>?
    var logEntries: [String] = []

    static func loadHistory() -> [Double] {
        let raw = UserDefaults.standard.array(forKey: "cuktech.power.history") as? [Double] ?? []
        return Array(raw.suffix(360))
    }

    func recordHistory(_ value: Double) {
        history.append((value * 10).rounded() / 10)
        if history.count > 360 { history.removeFirst(history.count - 360) }
        historyWrites = (historyWrites + 1) % 10
        if historyWrites == 0 {
            UserDefaults.standard.set(history, forKey: "cuktech.power.history")
        }
    }

    func logLine(_ text: String) {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let stamp = String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
        logEntries.append("[\(stamp)] \(text)")
        if logEntries.count > 300 { logEntries.removeFirst(logEntries.count - 300) }
    }

    func showToast(_ text: String) {
        toastText = text
        toastTask?.cancel()
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            if !Task.isCancelled { toastText = nil }
        }
    }

    func notifyEvent(_ title: String, _ body: String) {
        showToast("\(title): \(body)")
        logLine("\(title): \(body)")
        guard notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func buildLogText(_ ble: BLEManager) -> String {
        var lines: [String] = []
        lines.append("CUKTECH 10 ULTRA — log chẩn đoán")
        lines.append("Thời điểm xuất: \(ISO8601DateFormatter().string(from: Date()))")
        lines.append("Thiết bị: iPhone · iOS \(UIDevice.current.systemVersion)")
        lines.append("Chế độ: \(mode.rawValue) · giờ thức \(webClockText(wakeMinutes)) · thông báo \(notificationsEnabled ? "bật" : "tắt")")
        lines.append("--- BLE ---")
        lines.append("Trạng thái: \(ble.status)")
        lines.append("Thiết bị: \(ble.connectedName ?? "—")")
        lines.append("Firmware: \(ble.firmwareVersion)")
        lines.append("Xác thực MiOT: \(ble.isAuthenticated ? "có" : "không")")
        lines.append("Chế độ sạc (PIID 5): \(ble.selectedScene.map { String($0) } ?? "—")")
        lines.append("Nhỏ giọt cổng A: \(ble.usbALowCurrent.map { $0 ? "bật" : "tắt" } ?? "—")")
        lines.append("Tắt màn hình (PIID 6): \(ble.screenTimeout.map { String($0) } ?? "—")")
        lines.append("Tắt khi rảnh: \(ble.screenOffIdle.map { $0 ? "bật" : "tắt" } ?? "—")")
        lines.append("Khóa xoay: \(ble.screenDirLock.map { $0 ? "bật" : "tắt" } ?? "—")")
        lines.append("Mask cổng: \(ble.portMask.map { String($0) } ?? "—")")
        for port in 1...4 {
            let name = port == 4 ? "A" : "C\(port)"
            if let reading = ble.portReadings[port] {
                let proto = ble.portProtocols[port]?.label ?? "—"
                lines.append("Cổng \(name): \(String(format: "%.1f", reading.watts))W \(String(format: "%.1f", reading.voltageVolts))V \(String(format: "%.2f", reading.currentAmps))A · giao thức \(proto) · hẹn tắt \(ble.portCountdowns[port] ?? 0)p")
            } else {
                lines.append("Cổng \(name): chưa có số đo")
            }
        }
        lines.append("--- Lịch sử công suất (\(history.count) mẫu) ---")
        if let maxValue = history.max(), !history.isEmpty {
            let avg = history.reduce(0, +) / Double(history.count)
            lines.append("Cao nhất \(String(format: "%.1f", maxValue))W · trung bình \(String(format: "%.1f", avg))W · gần nhất \(String(format: "%.1f", history.last ?? 0))W")
        }
        lines.append("--- Nhật ký ---")
        lines.append(contentsOf: logEntries)
        return lines.joined(separator: "\n")
    }

    static func makePorts() -> [WebPortState] {
        [
            WebPortState(id: 1, name: "C1", kind: "C", tint: WP.orange, on: true, deviceIdx: 0, detecting: false, timerOff: nil, timerOn: nil),
            WebPortState(id: 2, name: "C2", kind: "C", tint: WP.cyan, on: true, deviceIdx: 2, detecting: false, timerOff: nil, timerOn: nil),
            WebPortState(id: 3, name: "C3", kind: "C", tint: WP.green, on: true, deviceIdx: 7, detecting: false, timerOff: nil, timerOn: nil),
            WebPortState(id: 4, name: "A1", kind: "A", tint: WP.violet, on: true, deviceIdx: 9, detecting: false, timerOff: nil, timerOn: nil)
        ]
    }

    // MARK: Qua đêm

    func remaining() -> Int {
        ((wakeMinutes - nowMinutes) % 1440 + 1440) % 1440
    }

    func stageIndex() -> Int {
        if nightEnded { return 3 }
        let value = remaining()
        if value == 0 { return 3 }
        if value > 360 { return 0 }
        if value > 180 { return 1 }
        return 2
    }

    func stageName(_ index: Int) -> String {
        ["Sạc", "Ổn định", "Nhỏ giọt", "Ngắt"][max(0, min(3, index))]
    }

    // MARK: Nguồn số liệu

    func resolved(_ ble: BLEManager) -> [ResolvedPort] {
        let live = ble.isAuthenticated
        return ports.map { port in
            let charger = webChargers[port.id - 1]
            if live {
                let reading = ble.portReadings[port.id]
                let proto = ble.portProtocols[port.id]
                let mask = ble.portMask
                let on: Bool = mask == nil ? port.on : ((mask! & UInt32(1 << (port.id - 1))) != 0)
                return ResolvedPort(id: port.id, name: port.name, kind: port.kind, tint: port.tint,
                                    max: charger.max,
                                    w: on ? (reading?.watts ?? 0) : 0,
                                    v: reading?.voltageVolts ?? 0,
                                    a: on ? (reading?.currentAmps ?? 0) : 0,
                                    proto: proto?.label ?? "—", protoKey: webProtoKey(proto?.label),
                                    deviceName: "Trực tiếp", on: on, detecting: false)
            }
            return ResolvedPort(id: port.id, name: port.name, kind: port.kind, tint: port.tint,
                                max: charger.max, w: 0, v: 0, a: 0,
                                proto: "—", protoKey: "scan",
                                deviceName: "Chưa kết nối", on: false, detecting: false)
        }
    }

    private func negotiate(_ port: WebPortState, device: WebDeviceSpec, charger: ChargerPortSpec) -> Negotiated {
        let low = charger.profiles[charger.profiles.count - 1]
        let devLow = device.profiles[device.profiles.count - 1]
        if port.detecting {
            return Negotiated(proto: "Đang dò…", key: "scan", v: 0, a: 0, w: 0, detecting: true)
        }
        if !port.on {
            let top = device.profiles[0]
            return Negotiated(proto: top.proto, key: top.key, v: 0, a: 0, w: 0, detecting: false)
        }
        if mode == .night && ai {
            let d5 = device.profiles.first { $0.v == low.v } ?? devLow
            let mult = Double([3, 2, 1, 0][stageIndex()])
            let a = min(low.a, charger.nightA * mult, d5.a)
            return Negotiated(proto: low.proto, key: low.key, v: low.v, a: a, w: low.v * a, detecting: false)
        }

        var match: (Profile, Double)?
        for dp in device.profiles {
            if let cp = charger.profiles.first(where: { $0.proto == dp.proto && $0.v == dp.v }) {
                match = (cp, min(cp.a, dp.a))
                break
            }
        }
        var chosen: Profile
        var amps: Double
        var maxA: Double
        if let match {
            chosen = match.0
            amps = match.1
            maxA = match.0.a
        } else {
            let d5 = device.profiles.first { $0.v == low.v } ?? devLow
            chosen = low
            amps = min(low.a, d5.a)
            maxA = low.a
        }
        if mode == .perf && boost { amps = min(maxA, amps * 1.06) }
        if mode == .night { amps = amps * 0.35 }
        var watts = chosen.v * amps
        if watts > charger.max {
            watts = charger.max
            amps = watts / chosen.v
        }
        return Negotiated(proto: chosen.proto, key: chosen.key, v: chosen.v, a: amps, w: watts, detecting: false)
    }

    // MARK: Thao tác

    func setMode(_ newMode: WebMode, ble: BLEManager) {
        let previous = mode
        mode = newMode
        if newMode == .perf { lastPerfApplied = nil }
        if previous == .perf && newMode != .perf {
            lastPerfApplied = nil
            restoreNormalOnDevice(ble, restoreLow: false)
        }
    }

    /// Bật/tắt hẳn chế độ Qua đêm: chỉ khi bật thì củ sạc mới bị áp thiết lập
    /// theo giai đoạn; tắt thì trả củ sạc về sạc bình thường.
    func setOvernight(_ enabled: Bool, ble: BLEManager) {
        overnightEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "cuktech.overnight.enabled")
        lastNightApplied = nil
        lastStageLogged = nil
        logLine("Sạc qua đêm → \(enabled ? "bật" : "tắt")")
        if enabled {
            nightEnded = false
            if ble.isAuthenticated {
                syncNight(ble, force: true)
                notifyEvent("Qua đêm", "Đã bật sạc qua đêm — áp dụng cho củ sạc")
            }
        } else if ble.isAuthenticated {
            let mask = ble.portMask ?? 0
            Task { @MainActor in
                if ble.selectedScene != 1 { _ = await ble.setScene(1) }
                if ble.usbALowCurrent == true { _ = await ble.setBool(0x0F, value: false) }
                for port in 1...4 where (mask & UInt32(1 << (port - 1))) != 0 {
                    _ = await ble.setPortCountdown(port, minutes: 0)
                }
            }
        }
    }

    private func restoreNormalOnDevice(_ ble: BLEManager, restoreLow: Bool) {
        guard ble.isAuthenticated else { return }
        let needScene = ble.selectedScene != 1
        let needLow = restoreLow && ble.usbALowCurrent == true
        guard needScene || needLow else { return }
        Task { @MainActor in
            if needScene { _ = await ble.setScene(1) }
            if needLow { _ = await ble.setBool(0x0F, value: false) }
        }
    }

    func togglePort(_ portId: Int, ble: BLEManager) {
        let index = portId - 1
        if ble.isAuthenticated {
            let current = resolved(ble)[index].on
            Task { @MainActor in _ = await ble.setPort(portId, enabled: !current) }
            return
        }
        ports[index].on.toggle()
        if ports[index].on {
            ports[index].detecting = true
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 800_000_000)
                if portId <= ports.count { ports[portId - 1].detecting = false }
            }
        }
    }

    func selectDevice(_ portId: Int, deviceIdx: Int, ble: BLEManager) {
        guard !ble.isAuthenticated else { return }
        let index = portId - 1
        guard index >= 0, index < ports.count, deviceIdx != ports[index].deviceIdx else { return }
        ports[index].deviceIdx = deviceIdx
        if ports[index].on {
            ports[index].detecting = true
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 800_000_000)
                ports[index].detecting = false
            }
        }
    }

    func timerText(_ port: WebPortState) -> String? {
        var items: [(String, Int, Int)] = []
        if let off = port.timerOff {
            items.append(("Tắt", off, ((off - nowMinutes) % 1440 + 1440) % 1440))
        }
        if let on = port.timerOn {
            items.append(("Bật", on, ((on - nowMinutes) % 1440 + 1440) % 1440))
        }
        guard let next = items.min(by: { $0.2 < $1.2 }) else { return nil }
        return "\(next.0) \(webClockText(next.1))"
    }

    func heartbeat(_ ble: BLEManager) {
        let now = webClockMinutes()
        let minuteChanged = now != nowMinutes
        if minuteChanged { nowMinutes = now }
        let live = ble.isAuthenticated

        for index in ports.indices {
            if let off = ports[index].timerOff, off == now {
                ports[index].timerOff = nil
                if live {
                    let id = ports[index].id
                    Task { @MainActor in _ = await ble.setPort(id, enabled: false) }
                } else if ports[index].on {
                    ports[index].on = false
                }
                notifyEvent("Hẹn giờ", "Đã tắt cổng \(ports[index].name)")
            }
            if let on = ports[index].timerOn, on == now {
                ports[index].timerOn = nil
                if live {
                    let id = ports[index].id
                    Task { @MainActor in _ = await ble.setPort(id, enabled: true) }
                } else if !ports[index].on {
                    ports[index].on = true
                }
                notifyEvent("Hẹn giờ", "Đã bật cổng \(ports[index].name)")
            }
        }

        if live && minuteChanged { recordHistory(ble.totalWatts) }

        if overnightEnabled {
            let stage = stageIndex()
            if lastStageLogged != stage {
                if let previous = lastStageLogged, previous != stage, !nightEnded {
                    notifyEvent("Qua đêm", "Chuyển sang giai đoạn \(stageName(stage))")
                }
                lastStageLogged = stage
            }
        } else {
            lastStageLogged = nil
        }

        if overnightEnabled && !nightEnded && remaining() == 0 {
            nightEnded = true
            notifyEvent("Qua đêm", "Đã ngắt sạc lúc \(webClockText(wakeMinutes))")
            if live {
                Task { @MainActor in await endNightOnDevice(ble) }
            } else {
                for index in ports.indices { ports[index].on = false }
            }
        }

        if overnightEnabled { syncNight(ble) }
        if mode == .perf && !overnightEnabled { syncPerf(ble) }
    }

    private func syncNight(_ ble: BLEManager, force: Bool = false) {
        guard ble.isAuthenticated, overnightEnabled, ai, !nightEnded else { return }
        let stage = stageIndex()
        if !force {
            guard lastNightApplied != stage else { return }
        }
        lastNightApplied = stage
        let targetScene: UInt8 = stage == 0 ? 1 : 4
        let targetLow = stage == 2
        let minutes = max(1, min(1440, remaining()))
        let mask = ble.portMask ?? 0
        let enabled = (1...4).filter { (mask & UInt32(1 << ($0 - 1))) != 0 }
        Task { @MainActor in
            if ble.selectedScene != targetScene { _ = await ble.setScene(targetScene) }
            if (ble.usbALowCurrent ?? false) != targetLow { _ = await ble.setBool(0x0F, value: targetLow) }
            for port in enabled { _ = await ble.setPortCountdown(port, minutes: minutes) }
        }
    }

    private func syncPerf(_ ble: BLEManager) {
        guard ble.isAuthenticated else { return }
        let target: UInt8 = boost ? 3 : 1
        guard lastPerfApplied != Int(target) else { return }
        lastPerfApplied = Int(target)
        Task { @MainActor in
            if ble.selectedScene != target { _ = await ble.setScene(target) }
        }
    }

    private func endNightOnDevice(_ ble: BLEManager) async {
        guard ble.isAuthenticated else { return }
        let mask = ble.portMask ?? 0
        for port in 1...4 where (mask & UInt32(1 << (port - 1))) != 0 {
            _ = await ble.setPort(port, enabled: false)
        }
        if ble.selectedScene != 1 { _ = await ble.setScene(1) }
        if ble.usbALowCurrent == true { _ = await ble.setBool(0x0F, value: false) }
        lastNightApplied = 3
    }

    func restartNight(_ ble: BLEManager) {
        nightEnded = false
        lastNightApplied = nil
        wakeMinutes = (webClockMinutes() + 8 * 60) % 1440
        if ble.isAuthenticated {
            Task { @MainActor in
                for port in 1...4 where ((ble.portMask ?? 0) & UInt32(1 << (port - 1))) == 0 {
                    _ = await ble.setPort(port, enabled: true)
                }
            }
        } else {
            for index in ports.indices { ports[index].on = true }
        }
    }

    func totals(_ ble: BLEManager) -> (total: Double, current: Double) {
        let list = resolved(ble)
        let total = list.reduce(0.0) { $0 + $1.w }
        let current = list.reduce(0.0) { $0 + ($1.on ? $1.a : 0) }
        return (total, current)
    }
}

// MARK: - Thành phần giao diện dùng chung

private struct WebSwitch: View {
    let isOn: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Capsule().fill(isOn ? tint : Color.white.opacity(0.14))
                Circle()
                    .fill(Color.white)
                    .frame(width: 17, height: 17)
                    .frame(maxWidth: .infinity, alignment: isOn ? .trailing : .leading)
                    .padding(2)
            }
            .frame(width: 38, height: 21)
        }
        .buttonStyle(.plain)
    }
}

private struct WebEyebrow: View {
    let text: String
    var color: Color = WP.dim

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .tracking(1.0)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

private struct WebPanelModifier: ViewModifier {
    var padding: CGFloat = 14
    var radius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius)
                    .fill(LinearGradient(colors: [WP.panelTop, WP.panelBottom], startPoint: .top, endPoint: .bottom))
            )
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(WP.panelBorder, lineWidth: 1))
    }
}

private extension View {
    func webPanel(padding: CGFloat = 14, radius: CGFloat = 20) -> some View {
        modifier(WebPanelModifier(padding: padding, radius: radius))
    }
}

private struct ProtoBadge: View {
    let text: String
    let key: String

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(webProtoColor(key))
            .lineLimit(1)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 5).fill(webProtoColor(key).opacity(0.14)))
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(webProtoColor(key).opacity(0.4), lineWidth: 1))
    }
}

private struct LoadRing: View {
    let pct: Double
    let color: Color
    var placeholder: Bool = false
    @State private var spin: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.094, green: 0.157, blue: 0.200), lineWidth: 9)
            if pct > 0.5 && !placeholder {
                Circle()
                    .trim(from: 0, to: CGFloat(min(1, pct / 100)))
                    .stroke(
                        AngularGradient(gradient: Gradient(colors: [color, WP.cyan, WP.violet, WP.amber, color]),
                                        center: .center),
                        style: StrokeStyle(lineWidth: 9, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90 + spin))
                    .onAppear {
                        spin = 0
                        withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                            spin = 360
                        }
                    }
            } else {
                Circle()
                    .trim(from: 0, to: 0.01)
                    .stroke(Color(red: 0.13, green: 0.2, blue: 0.24), lineWidth: 9)
            }
            VStack(spacing: 2) {
                Text(placeholder ? "—" : "\(Int(pct.rounded()))%")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(pct > 0.5 && !placeholder ? color : WP.muted)
                Text("Tải thực")
                    .font(.system(size: 9))
                    .foregroundStyle(WP.muted)
            }
        }
        .frame(width: 92, height: 92)
    }
}

private struct PowerChart: View {
    let pct: Double

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let height = max(1, geo.size.height)
            let points: [CGPoint] = (0..<28).map { index in
                let t = Double(index) / 27.0
                let wobble = sin(Double(index) * 0.85) * 5 + sin(Double(index) * 1.9) * 3
                let value = max(3, min(100, pct * (0.84 + 0.16 * t) + wobble * (1 - t * 0.7)))
                return CGPoint(x: 4 + t * (width - 8), y: height - 8 - (value / 100) * (height - 16))
            }
            ZStack {
                linePath(points, close: true)
                    .fill(LinearGradient(colors: [WP.cyan.opacity(0.32), WP.cyan.opacity(0)], startPoint: .top, endPoint: .bottom))
                linePath(points, close: false)
                    .stroke(LinearGradient(colors: [WP.cyan, WP.orange], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                if let last = points.last {
                    Circle().fill(WP.amber).frame(width: 7, height: 7).position(last)
                }
            }
        }
    }

    private func linePath(_ points: [CGPoint], close: Bool) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        if close, let last = points.last {
            path.addLine(to: CGPoint(x: last.x, y: 0))
            path.addLine(to: CGPoint(x: first.x, y: 0))
            path.closeSubpath()
        }
        return path
    }
}

private struct HistoryChart: View {
    let values: [Double]

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let height = max(1, geo.size.height)
            if values.count < 2 {
                Text("Chưa có lịch sử công suất — kết nối củ sạc để bắt đầu ghi")
                    .font(.system(size: 11))
                    .foregroundStyle(WP.dim)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                let peak = max(120, values.max() ?? 120)
                let points: [CGPoint] = values.enumerated().map { index, value in
                    let t = Double(index) / Double(values.count - 1)
                    let ratio = max(0, value) / peak
                    return CGPoint(x: 4 + t * (width - 8), y: height - 8 - ratio * (height - 16))
                }
                ZStack {
                    linePath(points, close: true)
                        .fill(LinearGradient(colors: [WP.cyan.opacity(0.32), WP.cyan.opacity(0)], startPoint: .top, endPoint: .bottom))
                    linePath(points, close: false)
                        .stroke(LinearGradient(colors: [WP.cyan, WP.orange], startPoint: .leading, endPoint: .trailing),
                                style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    if let last = points.last {
                        Circle().fill(WP.amber).frame(width: 7, height: 7).position(last)
                    }
                }
            }
        }
    }

    private func linePath(_ points: [CGPoint], close: Bool) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        if close, let last = points.last {
            path.addLine(to: CGPoint(x: last.x, y: 0))
            path.addLine(to: CGPoint(x: first.x, y: 0))
            path.closeSubpath()
        }
        return path
    }
}

private struct AllocRow: View {
    let name: String
    let w: Double
    let maxW: Double
    let tint: Color
    let on: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text(name)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(WP.text)
                .frame(width: 22, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.071, green: 0.125, blue: 0.157))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(4, geo.size.width * (on ? min(1, w / maxW) : 0)))
                }
            }
            .frame(height: 8)
            HStack(spacing: 1) {
                Text(String(format: "%.1f", w))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(WP.text)
                Text("W")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(WP.cyan)
            }
            .frame(width: 54, alignment: .trailing)
        }
        .opacity(on ? 1 : 0.45)
    }
}

private struct Chip: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(WP.cyan)
            Text(text)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(WP.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(WP.inner))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(WP.panelBorder, lineWidth: 1))
    }
}

// MARK: - Màn hình chính

struct WebRootView: View {
    @EnvironmentObject private var ble: BLEManager
    @StateObject private var model = WebAppModel()
    @State private var detailPort: Int?
    @State private var showBluetooth = false
    @State private var showSettings = false
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            LinearGradient(colors: [WP.bg, Color(red: 0.024, green: 0.043, blue: 0.059)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 8) {
                header
                switch model.mode {
                case .auto:
                    OverviewView(model: model, ble: ble, openPort: { detailPort = $0 })
                case .perf:
                    PerfView(model: model, ble: ble)
                case .night:
                    NightView(model: model, ble: ble)
                }
                modeBar
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 6)

            if let toast = model.toastText {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(red: 0.812, green: 0.933, blue: 0.969))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.059, green: 0.165, blue: 0.200)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.106, green: 0.290, blue: 0.345), lineWidth: 1))
                        .padding(.horizontal, 24)
                        .padding(.bottom, 74)
                }
                .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(ticker) { _ in model.heartbeat(ble) }
        .onChange(of: ble.status) { value in model.logLine("BLE: \(value)") }
        .onChange(of: ble.isAuthenticated) { value in
            if value { model.notifyEvent("Bluetooth", "Đã xác thực CUKTECH — đang đọc số đo trực tiếp") }
        }
        .sheet(item: Binding(get: { detailPort.map { PortTarget(id: $0) } }, set: { detailPort = $0?.id })) { target in
            PortDetailSheet(model: model, ble: ble, port: target.id)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showBluetooth) {
            WebBluetoothSheet(ble: ble, model: model)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet(model: model, ble: ble)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        let live = ble.isAuthenticated
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Text("CUKTECH 10 ULTRA")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(WP.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("120W GaN")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.047, green: 0.110, blue: 0.133)))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(red: 0.122, green: 0.224, blue: 0.267), lineWidth: 1))
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Image(systemName: "thermometer.medium")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(WP.green)
                    Text(live ? "LIVE" : "—")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(WP.text)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color(red: 0.047, green: 0.082, blue: 0.102)))
                .overlay(Capsule().stroke(WP.panelBorder, lineWidth: 1))
            }
            HStack(spacing: 8) {
                Button { showBluetooth = true } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(ble.isAuthenticated ? WP.green : (ble.connectedName != nil ? WP.amber : Color(red: 0.357, green: 0.435, blue: 0.482)))
                            .frame(width: 7, height: 7)
                        Text(ble.isAuthenticated || ble.connectedName != nil
                             ? (ble.connectedName ?? "CUKTECH 10 Ultra") + " · Đã kết nối"
                             : "Chưa kết nối BLE")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(WP.muted)
                        Text("• 220V AC")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(WP.muted.opacity(0.7))
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .frame(width: 26, height: 26)
                        .background(RoundedRectangle(cornerRadius: 9).fill(WP.inner))
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(WP.panelBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var modeBar: some View {
        HStack(spacing: 5) {
            ForEach(WebMode.allCases, id: \.self) { item in
                let active = model.mode == item
                Button {
                    model.setMode(item, ble: ble)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 12, weight: .bold))
                        Text(item.title)
                            .font(.system(size: 11.5, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(active ? Color(red: 0.059, green: 0.165, blue: 0.200) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(active ? Color(red: 0.106, green: 0.290, blue: 0.345) : Color.clear, lineWidth: 1)
                    )
                    .shadow(color: active ? WP.cyan.opacity(0.35) : .clear, radius: 8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.039, green: 0.071, blue: 0.094)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(WP.panelBorder, lineWidth: 1))
    }
}

private struct PortTarget: Identifiable {
    let id: Int
}

// MARK: - Tab Tự động

private struct OverviewView: View {
    @ObservedObject var model: WebAppModel
    @ObservedObject var ble: BLEManager
    let openPort: (Int) -> Void

    var body: some View {
        let live = ble.isAuthenticated
        let ports = model.resolved(ble)
        let total = ports.reduce(0.0) { $0 + $1.w }
        let pct = live ? min(100, total / 120 * 100) : 0
        let eff = min(96, Int((78 + pct * 0.17).rounded()))
        let color = live ? webLoadColor(pct) : WP.muted
        VStack(spacing: 9) {
            totalPanel(total: total, pct: pct, eff: eff, color: color, ports: ports, live: live)
            HStack {
                Text("4 CỔNG SẠC (2×2)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(red: 0.780, green: 0.847, blue: 0.878))
                Spacer()
                Text("Chạm ô để xem chi tiết")
                    .font(.system(size: 10.5))
                    .foregroundStyle(WP.dim)
            }
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    portCard(ports[0], live: live)
                    portCard(ports[1], live: live)
                }
                .frame(maxHeight: .infinity)
                HStack(spacing: 10) {
                    portCard(ports[2], live: live)
                    portCard(ports[3], live: live)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
    }

    private func totalPanel(total: Double, pct: Double, eff: Int, color: Color, ports: [ResolvedPort], live: Bool) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                LoadRing(pct: pct, color: color, placeholder: !live)
                VStack(alignment: .leading, spacing: 4) {
                    WebEyebrow(text: "TỔNG CÔNG SUẤT")
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(live ? String(format: "%.1f", total) : "—")
                            .font(.system(size: 38, weight: .heavy, design: .rounded))
                            .foregroundStyle(color)
                            .shadow(color: color.opacity(0.4), radius: 10)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text("W")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(red: 0.498, green: 0.890, blue: 0.937))
                    }
                    HStack(spacing: 6) {
                        Text("/ 120W Max")
                            .font(.system(size: 12))
                            .foregroundStyle(Color(red: 0.545, green: 0.631, blue: 0.678))
                        Text(live ? "\(eff)% hiệu suất" : "Chưa kết nối")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(live ? WP.green : WP.muted)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 6).fill((live ? WP.green : WP.muted).opacity(0.1)))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke((live ? WP.green : WP.muted).opacity(0.25), lineWidth: 1))
                    }
                }
                Spacer(minLength: 0)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.071, green: 0.125, blue: 0.157))
                    Capsule()
                        .fill(LinearGradient(colors: [WP.cyan, Color(red: 0.498, green: 0.702, blue: 1.0), WP.orange],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: live ? max(4, geo.size.width * pct / 100) : 0)
                }
            }
            .frame(height: 8)
            tftStrip(ports: ports, live: live)
        }
        .webPanel()
    }

    private func tftStrip(ports: [ResolvedPort], live: Bool) -> some View {
        var title = "Chưa kết nối củ sạc"
        if live {
            if let top = ports.filter({ $0.on && $0.proto != "—" }).max(by: { $0.w < $1.w }) {
                title = "\(top.proto) • \(Int(top.w.rounded()))W"
            } else {
                title = ports.contains(where: { $0.on }) ? "Đang sạc • Chưa thoả thuận giao thức" : "Chưa có cổng sạc"
            }
        }
        return HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [Color(red: 0.298, green: 0.788, blue: 0.863), Color(red: 0.227, green: 0.498, blue: 0.620)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 4, height: 30)
            VStack(alignment: .leading, spacing: 3) {
                WebEyebrow(text: live ? "MÀN HÌNH TFT CỦ SẠC • TRỰC TIẾP" : "MÀN HÌNH TFT CỦ SẠC")
                Text(title)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(WP.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 4)
            HStack(alignment: .bottom, spacing: 7) {
                ForEach(ports) { port in
                    VStack(spacing: 3) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.075, green: 0.125, blue: 0.161)).frame(width: 9, height: 34)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(port.on ? port.tint : Color(red: 0.106, green: 0.169, blue: 0.204))
                                .frame(width: 9, height: max(4, 34 * (port.on ? min(1, port.w / port.max) : 0.1)))
                        }
                        Text(port.name)
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(WP.dim)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.039, green: 0.071, blue: 0.094)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(WP.panelBorder, lineWidth: 1))
    }

    private func portCard(_ port: ResolvedPort, live: Bool) -> some View {
        let state = model.ports[port.id - 1]
        return VStack(alignment: .leading, spacing: 3) {
            HStack {
                Image(systemName: port.kind == "C" ? "capsule" : "rectangle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(port.tint)
                Spacer()
                WebSwitch(isOn: live && port.on, tint: WP.cyan) {
                    model.togglePort(port.id, ble: ble)
                }
                .disabled(!live)
                .opacity(live ? 1 : 0.5)
            }
            Spacer(minLength: 2)
            HStack(spacing: 5) {
                Text(port.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(WP.text)
                Text("\(Int(port.max))W")
                    .font(.system(size: 10))
                    .foregroundStyle(WP.muted)
                Spacer(minLength: 2)
                if let text = model.timerText(state) {
                    Text(text)
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(WP.amber)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 2)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(live ? (port.detecting ? "—" : String(format: "%.1f", port.w)) : "—")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(WP.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("W")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color(red: 0.498, green: 0.890, blue: 0.937))
            }
            Spacer(minLength: 2)
            Text(live ? (port.on ? (port.detecting ? "Đang đàm phán…" : String(format: "%.0fV / %.2fA", port.v, port.a)) : "Không tải") : "Chưa kết nối")
                .font(.system(size: 10))
                .foregroundStyle(WP.muted)
                .lineLimit(1)
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                ProtoBadge(text: port.proto, key: port.protoKey)
                Spacer(minLength: 2)
                Text(port.deviceName)
                    .font(.system(size: 9.5))
                    .foregroundStyle(WP.muted)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: [WP.cardTop, WP.cardBottom], startPoint: .top, endPoint: .bottom))
        )
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(port.tint.opacity(port.on ? 1 : 0.55), lineWidth: 1))
        .shadow(color: port.on ? port.tint.opacity(0.25) : .clear, radius: 8)
        .opacity(live ? (port.on ? 1 : 0.55) : 0.8)
        .contentShape(Rectangle())
        .onTapGesture { openPort(port.id) }
    }
}

// MARK: - Tab Hiệu năng

private struct PerfView: View {
    @ObservedObject var model: WebAppModel
    @ObservedObject var ble: BLEManager

    var body: some View {
        let ports = model.resolved(ble)
        let total = ports.reduce(0.0) { $0 + $1.w }
        let current = ports.reduce(0.0) { $0 + ($1.on ? $1.a : 0) }
        let pct = min(100, total / 120 * 100)
        let eff = min(96, Int((78 + pct * 0.17).rounded()))
        let color = total > 0.05 ? webLoadColor(pct) : WP.muted
        let live = ble.isAuthenticated
        VStack(spacing: 9) {
            VStack(spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        WebEyebrow(text: "CÔNG SUẤT HIỆU NĂNG")
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(live ? String(format: "%.1f", total) : "—")
                                .font(.system(size: 34, weight: .heavy, design: .rounded))
                                .foregroundStyle(color)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text("W")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color(red: 0.498, green: 0.890, blue: 0.937))
                        }
                        HStack(spacing: 6) {
                            Text("/ 120W Max")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Color(red: 0.545, green: 0.631, blue: 0.678))
                            Text(live ? "\(eff)% hiệu suất" : "Chưa kết nối")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(live ? WP.green : WP.muted)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 6).fill((live ? WP.green : WP.muted).opacity(0.1)))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke((live ? WP.green : WP.muted).opacity(0.25), lineWidth: 1))
                        }
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 4) {
                        Text("BOOST")
                            .font(.system(size: 9, weight: .black))
                            .tracking(0.8)
                            .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        WebSwitch(isOn: model.boost, tint: WP.cyan) {
                            model.boost.toggle()
                        }
                        .disabled(!live)
                        .opacity(live ? 1 : 0.5)
                        Text(live ? (model.boost ? "MAX PORT" : "AI AUTO") : "Chưa kết nối")
                            .font(.system(size: 8.5))
                            .foregroundStyle(WP.dim)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(WP.inner))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(WP.panelBorder, lineWidth: 1))
                }
                HStack(spacing: 8) {
                    Chip(symbol: "thermometer.medium", text: "—")
                    Chip(symbol: "bolt.fill", text: "220V AC")
                    Chip(symbol: "gauge", text: live ? String(format: "%.1fA", current) : "—")
                }
            }
            .webPanel()

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    WebEyebrow(text: "ĐƯỜNG CONG CÔNG SUẤT")
                    Spacer()
                    HStack(spacing: 4) {
                        chartTab("60 giây", active: !model.showHistory) { model.showHistory = false }
                        chartTab("Lịch sử", active: model.showHistory) { model.showHistory = true }
                    }
                }
                if !live {
                    Text("Chưa kết nối củ sạc — chưa có đường cong công suất")
                        .font(.system(size: 11))
                        .foregroundStyle(WP.dim)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if model.showHistory {
                    HistoryChart(values: model.history)
                } else {
                    PowerChart(pct: pct)
                }
            }
            .webPanel()
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    WebEyebrow(text: "PHÂN BỔ THEO CỔNG")
                    Spacer()
                    Text(live ? "Trực tiếp · \(liveSceneName)" : "Chưa kết nối")
                        .font(.system(size: 10))
                        .foregroundStyle(WP.dim)
                        .lineLimit(1)
                }
                HStack(spacing: 5) {
                    sceneChip(1, "AI AUTO")
                    sceneChip(2, "APPLE FOCUS")
                    sceneChip(3, "MAX PORT")
                    sceneChip(4, "BALANCED")
                }
                VStack(spacing: 8) {
                    ForEach(ports) { port in
                        AllocRow(name: port.name, w: port.w, maxW: port.max, tint: port.tint, on: port.on)
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .webPanel()
            .frame(maxHeight: .infinity)
        }
    }

    private func chartTab(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(active ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.muted)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(active ? Color(red: 0.059, green: 0.165, blue: 0.200) : WP.inner))
                .overlay(Capsule().stroke(active ? Color(red: 0.106, green: 0.290, blue: 0.345) : WP.panelBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func sceneChip(_ id: UInt8, _ title: String) -> some View {
        let current: UInt8 = ble.isAuthenticated ? (ble.selectedScene ?? model.sceneChoice) : model.sceneChoice
        let active = current == id
        return Button {
            model.sceneChoice = id
            if ble.isAuthenticated {
                Task { @MainActor in _ = await ble.setScene(id) }
            }
            model.logLine("Cài đặt scene → \(title)")
        } label: {
            Text(title)
                .font(.system(size: 8.5, weight: .bold))
                .foregroundStyle(active ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color(red: 0.059, green: 0.165, blue: 0.200) : WP.inner))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? Color(red: 0.106, green: 0.290, blue: 0.345) : WP.panelBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!ble.isAuthenticated)
        .opacity(ble.isAuthenticated ? 1 : 0.5)
    }

    private var liveSceneName: String {
        switch ble.selectedScene {
        case 1: return "AI AUTO"
        case 2: return "APPLE FOCUS"
        case 3: return "MAX PORT"
        case 4: return "BALANCED"
        default: return "—"
        }
    }
}

// MARK: - Tab Qua đêm

private struct NightView: View {
    @ObservedObject var model: WebAppModel
    @ObservedObject var ble: BLEManager

    var body: some View {
        let ports = model.resolved(ble)
        let total = ports.reduce(0.0) { $0 + $1.w }
        let current = ports.reduce(0.0) { $0 + ($1.on ? $1.a : 0) }
        let pct = min(100, total / 120 * 100)
        let color = total > 0.05 ? webLoadColor(pct) : WP.muted
        let live = ble.isAuthenticated
        let stage = model.stageIndex()
        let remaining = model.remaining()
        let wake = webClockText(model.wakeMinutes)
        VStack(spacing: 9) {
            VStack(spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Circle().fill(WP.cyan).frame(width: 6, height: 6)
                            WebEyebrow(text: model.overnightEnabled ? "\((model.ai ? "AI QUA ĐÊM" : "QUA ĐÊM")) • \(model.stageName(stage).uppercased())" : "QUA ĐÊM • ĐANG TẮT", color: Color(red: 0.561, green: 0.902, blue: 0.949))
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(live ? String(format: "%.1f", total) : "—")
                                .font(.system(size: 34, weight: .heavy, design: .rounded))
                                .foregroundStyle(color)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text("W")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color(red: 0.498, green: 0.890, blue: 0.937))
                        }
                        HStack(spacing: 6) {
                            Text("/ 120W Max")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Color(red: 0.545, green: 0.631, blue: 0.678))
                            Text(!model.overnightEnabled ? "Đang tắt" : (model.nightEnded ? "Đã ngắt lúc \(wake)" : (live ? "Số đo trực tiếp" : "Chưa kết nối")))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Color(red: 0.498, green: 0.890, blue: 0.937))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .background(RoundedRectangle(cornerRadius: 6).fill(WP.cyan.opacity(0.1)))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(WP.cyan.opacity(0.3), lineWidth: 1))
                        }
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 4) {
                        Text("AI")
                            .font(.system(size: 9, weight: .black))
                            .tracking(0.8)
                            .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        WebSwitch(isOn: model.ai, tint: WP.cyan) {
                            model.ai.toggle()
                        }
                        .disabled(!live || !model.overnightEnabled)
                        .opacity(live && model.overnightEnabled ? 1 : 0.5)
                        Text(model.ai ? "Đang bật" : "Đang tắt")
                            .font(.system(size: 8.5))
                            .foregroundStyle(WP.dim)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(WP.inner))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(WP.panelBorder, lineWidth: 1))
                }
                HStack(spacing: 8) {
                    Chip(symbol: "thermometer.medium", text: "—")
                    Chip(symbol: "gauge", text: live ? String(format: "%.1fA", current) : "—")
                    Chip(symbol: "moon.stars.fill", text: wake)
                }
            }
            .webPanel()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    WebEyebrow(text: "LỘ TRÌNH SẠC QUA ĐÊM")
                    Spacer()
                    Text(!model.overnightEnabled ? "Chưa bật" : (model.nightEnded ? "Đã ngắt lúc \(wake)" : "Ngắt lúc \(wake)"))
                        .font(.system(size: 10))
                        .foregroundStyle(WP.dim)
                }
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(model.overnightEnabled ? "Sạc qua đêm đang bật" : "Sạc qua đêm đang tắt")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(model.overnightEnabled ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.muted)
                        Text(model.overnightEnabled
                             ? "Củ sạc tự hạ dòng theo giai đoạn tới giờ thức dậy"
                             : "Chỉ bật khi đi ngủ — ban ngày củ sạc sạc bình thường")
                            .font(.system(size: 9))
                            .foregroundStyle(WP.dim)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    WebSwitch(isOn: model.overnightEnabled, tint: WP.cyan) {
                        model.setOvernight(!model.overnightEnabled, ble: ble)
                    }
                }
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { index in
                        VStack(spacing: 4) {
                            Circle()
                                .fill(index < stage ? WP.green.opacity(0.8) : (index == stage ? WP.cyan : Color(red: 0.106, green: 0.169, blue: 0.204)))
                                .frame(width: 11, height: 11)
                                .shadow(color: index == stage ? WP.cyan : .clear, radius: 5)
                            Text(model.stageName(index))
                                .font(.system(size: 9, weight: index == stage ? .bold : .semibold))
                                .foregroundStyle(index == stage ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.dim)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                HStack(spacing: 6) {
                    Text("Thức dậy lúc")
                        .font(.system(size: 10.5))
                        .foregroundStyle(WP.muted)
                    Spacer(minLength: 2)
                    Button { model.wakeMinutes = (model.wakeMinutes - 30 + 1440) % 1440 } label: {
                        Image(systemName: "minus").font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                            .frame(width: 26, height: 26)
                            .background(RoundedRectangle(cornerRadius: 8).fill(WP.inner))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(WP.panelBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    Text(wake)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(WP.text)
                        .frame(minWidth: 42)
                    Button { model.wakeMinutes = (model.wakeMinutes + 30) % 1440 } label: {
                        Image(systemName: "plus").font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                            .frame(width: 26, height: 26)
                            .background(RoundedRectangle(cornerRadius: 8).fill(WP.inner))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(WP.panelBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    Text(model.nightEnded ? "Đã ngắt" : "Còn \(remaining / 60)h\(String(format: "%02d", remaining % 60))")
                        .font(.system(size: 10))
                        .foregroundStyle(WP.dim)
                        .lineLimit(1)
                        .frame(minWidth: 66, alignment: .trailing)
                }
                if live {
                    Text(deviceNote())
                        .font(.system(size: 9.5))
                        .foregroundStyle(WP.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if model.nightEnded {
                    Button { model.restartNight(ble) } label: {
                        Text("Bắt đầu lại")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.059, green: 0.165, blue: 0.200)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.106, green: 0.290, blue: 0.345), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .webPanel()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    WebEyebrow(text: "DÒNG AI CẤP CHO TỪNG CỔNG")
                    Spacer()
                    Text("\(ports.filter { $0.on }.count) cổng ngủ")
                        .font(.system(size: 10))
                        .foregroundStyle(WP.dim)
                }
                VStack(spacing: 8) {
                    ForEach(ports) { port in
                        AllocRow(name: port.name, w: port.w, maxW: port.max, tint: port.tint, on: port.on)
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .webPanel()
            .frame(maxHeight: .infinity)
        }
    }

    private func deviceNote() -> String {
        var parts: [String] = []
        switch ble.selectedScene {
        case 1: parts.append("chế độ AI AUTO")
        case 2: parts.append("chế độ APPLE FOCUS")
        case 3: parts.append("chế độ MAX PORT")
        case 4: parts.append("chế độ BALANCED")
        default: break
        }
        if let low = ble.usbALowCurrent {
            parts.append("nhỏ giọt A \(low ? "bật" : "tắt")")
        }
        let countdowns = (1...4).compactMap { port -> String? in
            guard let value = ble.portCountdowns[port], value > 0 else { return nil }
            return "\(port == 4 ? "A" : "C\(port)") \(value)p"
        }
        if !countdowns.isEmpty {
            parts.append("hẹn tắt " + countdowns.joined(separator: " · "))
        }
        if parts.isEmpty {
            return "Củ sạc chưa có thiết lập qua đêm — chỉnh giờ thức dậy để đồng bộ"
        }
        return "Củ sạc: " + parts.joined(separator: " · ")
    }
}

// MARK: - Bảng chi tiết cổng

private struct PortDetailSheet: View {
    @ObservedObject var model: WebAppModel
    @ObservedObject var ble: BLEManager
    let port: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let resolved = model.resolved(ble)
        let info = resolved[port - 1]
        let state = model.ports[port - 1]
        let live = ble.isAuthenticated
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        WebEyebrow(text: "CỔNG \(info.name) • TỐI ĐA \(Int(info.max))W")
                        Text("\(info.name) — \(info.deviceName)")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(WP.text)
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(WP.muted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(WP.inner))
                            .overlay(Circle().stroke(WP.panelBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(live ? (info.detecting ? "—" : String(format: "%.1f", info.w)) : "—")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundStyle(WP.text)
                    Text("W")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color(red: 0.498, green: 0.890, blue: 0.937))
                }
                VStack(spacing: 0) {
                    infoRow("Giao thức nhận diện") {
                        ProtoBadge(text: info.proto, key: info.protoKey)
                    }
                    infoRow("Điện áp / dòng") {
                        Text(live ? (info.on && !info.detecting ? String(format: "%.0fV / %.2fA", info.v, info.a) : (info.detecting ? "Đang đàm phán…" : "Không tải")) : "Chưa kết nối")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(WP.text)
                    }
                    infoRow("Công suất tối đa cổng") {
                        Text("\(Int(info.max))W")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(WP.text)
                    }
                    if live, let countdown = ble.portCountdowns[port], countdown > 0 {
                        infoRow("Hẹn tắt trên củ sạc") {
                            Text("\(countdown) phút")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(WP.text)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    WebEyebrow(text: "HẸN GIỜ BẬT / TẮT")
                    timerRow(title: "Tắt cổng lúc", value: state.timerOff, onChange: { setOffTimer($0) })
                    timerRow(title: "Bật cổng lúc", value: state.timerOn, onChange: { model.ports[port - 1].timerOn = $0 })
                }
                VStack(alignment: .leading, spacing: 6) {
                    WebEyebrow(text: "THIẾT BỊ NHẬN DIỆN")
                    Text(live ? "Củ sạc tự nhận diện thiết bị qua giao thức (PD / QC / PPS / Mi Turbo…) — app chỉ hiển thị những gì máy báo về." : "Chưa kết nối củ sạc — chưa có dữ liệu thiết bị.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(WP.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    model.togglePort(port, ble: ble)
                } label: {
                    Text(info.on ? "Tắt cổng này" : "Bật cổng này")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.059, green: 0.165, blue: 0.200)))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(red: 0.106, green: 0.290, blue: 0.345), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(!live)
                .opacity(live ? 1 : 0.5)
            }
            .padding(18)
        }
        .background(WP.bg.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func setOffTimer(_ value: Int?) {
        model.ports[port - 1].timerOff = value
        guard ble.isAuthenticated else { return }
        if let value {
            let delta = ((value - webClockMinutes()) % 1440 + 1440) % 1440
            let minutes = max(1, min(1440, delta == 0 ? 1440 : delta))
            Task { @MainActor in _ = await ble.setPortCountdown(port, minutes: minutes) }
        } else {
            Task { @MainActor in _ = await ble.setPortCountdown(port, minutes: 0) }
        }
    }

    private func infoRow<Content: View>(_ title: String, @ViewBuilder value: () -> Content) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(WP.muted)
            Spacer()
            value()
        }
        .padding(.vertical, 11)
        .overlay(Rectangle().fill(WP.panelBorder.opacity(0.6)).frame(height: 1), alignment: .bottom)
    }

    private func timerRow(title: String, value: Int?, onChange: @escaping (Int?) -> Void) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11.5))
                .foregroundStyle(WP.muted)
            Spacer()
            if let value {
                Button { onChange((value - 30 + 1440) % 1440) } label: {
                    Text("−").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .frame(width: 26, height: 26)
                        .background(RoundedRectangle(cornerRadius: 8).fill(WP.inner))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(WP.panelBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                Text(webClockText(value))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(WP.text)
                    .frame(minWidth: 42)
                Button { onChange((value + 30) % 1440) } label: {
                    Text("+").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .frame(width: 26, height: 26)
                        .background(RoundedRectangle(cornerRadius: 8).fill(WP.inner))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(WP.panelBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                Button { onChange(nil) } label: {
                    Text("✕").font(.system(size: 10, weight: .bold)).foregroundStyle(WP.muted)
                        .frame(width: 26, height: 26)
                        .background(RoundedRectangle(cornerRadius: 8).fill(WP.inner))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(WP.panelBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                Button { onChange((webClockMinutes() + 30) % 1440) } label: {
                    Text("+ Đặt hẹn")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.059, green: 0.165, blue: 0.200)))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.106, green: 0.290, blue: 0.345), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 10).fill(WP.inner))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(WP.panelBorder, lineWidth: 1))
    }
}

// MARK: - Bảng kết nối Bluetooth

private struct WebBluetoothSheet: View {
    @ObservedObject var ble: BLEManager
    @ObservedObject var model: WebAppModel
    @Environment(\.dismiss) private var dismiss
    @State private var tokenInput = ""
    @StateObject private var xiaomi = XiaomiCloudClient()
    @State private var showXiaomi = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        WebEyebrow(text: "KẾT NỐI BLUETOOTH")
                        Text("CUKTECH 10 Ultra")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(WP.text)
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(WP.muted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(WP.inner))
                            .overlay(Circle().stroke(WP.panelBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(ble.isAuthenticated ? WP.green : (ble.connectedName != nil ? WP.amber : WP.muted))
                        .frame(width: 7, height: 7)
                        .padding(.top, 4)
                    Text(ble.status)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(red: 0.718, green: 0.788, blue: 0.824))
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 6) {
                    WebEyebrow(text: "MÃ TOKEN MIOT (KHÔNG BẮT BUỘC • 24 KÝ TỰ HEX)")
                    TextField("Bỏ trống nếu chưa có token", text: $tokenInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(WP.text)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(WP.inner))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(WP.panelBorder, lineWidth: 1))
                }
                Button { ble.saveToken(hex: tokenInput) } label: {
                    Text("LƯU TOKEN")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.059, green: 0.165, blue: 0.200)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.106, green: 0.290, blue: 0.345), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button { showXiaomi = true } label: {
                    Text("Đăng nhập Xiaomi để tự lấy mã token")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .underline()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.plain)

                Button { ble.scan() } label: {
                    Text(ble.isScanning ? "ĐANG QUÉT…" : "QUÉT THIẾT BỊ CUKTECH")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.059, green: 0.165, blue: 0.200)))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(red: 0.106, green: 0.290, blue: 0.345), lineWidth: 1))
                }
                .buttonStyle(.plain)

                if !ble.devices.isEmpty {
                    VStack(spacing: 6) {
                        ForEach(ble.devices) { device in
                            Button { ble.connect(device.id) } label: {
                                HStack {
                                    Image(systemName: device.isCharger ? "bolt.circle.fill" : "dot.radiowaves.left.and.right")
                                        .foregroundStyle(device.isCharger ? WP.cyan : WP.muted)
                                    Text(device.name)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(WP.text)
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(device.rssi) dBm")
                                        .font(.system(size: 10))
                                        .foregroundStyle(WP.dim)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(RoundedRectangle(cornerRadius: 10).fill(WP.inner))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(WP.panelBorder, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if ble.connectedName != nil {
                    Button { ble.disconnect() } label: {
                        Text("NGẮT KẾT NỐI")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(WP.amber)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.114, green: 0.078, blue: 0.078)))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(red: 0.227, green: 0.169, blue: 0.169), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                ShareLink(item: model.buildLogText(ble)) {
                    Text("TẢI LOG CHẨN ĐOÁN (.txt)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.561, green: 0.902, blue: 0.949))
                        .underline()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }

                VStack(spacing: 0) {
                    row("Thiết bị", ble.connectedName ?? "—")
                    row("Firmware", ble.firmwareVersion)
                    row("Xác thực MiOT", ble.isAuthenticated ? "Đã xác thực" : "Chưa xác thực")
                    row("Chế độ hiển thị", ble.isAuthenticated ? "Trực tiếp từ củ sạc" : "Mô phỏng")
                }
                Text("Tắt hẳn Mi Home / Xiaomi Home trước khi ghép — củ sạc chỉ nhận một kết nối Bluetooth. Không có token vẫn ghép nối được; số đo trực tiếp và điều khiển cổng cần token MiOT 24 ký tự hex. Token chỉ lưu trên máy này.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(WP.dim)
                    .fixedSize(horizontal: false, vertical: true)
                if !ble.protocolStatus.isEmpty {
                    Text("Trạng thái MiOT: \(ble.protocolStatus)")
                        .font(.system(size: 10))
                        .foregroundStyle(WP.amber)
                }
            }
            .padding(18)
        }
        .background(WP.bg.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            if let data = CuktechSecrets.loadToken() {
                tokenInput = data.map { String(format: "%02x", $0) }.joined()
            }
        }
        .sheet(isPresented: $showXiaomi) {
            XiaomiLoginSheet(client: xiaomi) { token, _ in
                tokenInput = token
                ble.saveToken(hex: token)
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(WP.muted)
            Spacer()
            Text(value)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(WP.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 10)
        .overlay(Rectangle().fill(WP.panelBorder.opacity(0.6)).frame(height: 1), alignment: .bottom)
    }
}

// MARK: - Đăng nhập Xiaomi bằng mã QR

private struct XiaomiLoginSheet: View {
    @ObservedObject var client: XiaomiCloudClient
    let onToken: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if let image = client.qrImage {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 180, height: 180)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06))
                        ProgressView()
                    }
                    .frame(width: 196, height: 196)
                }
                Text(client.status)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                if let url = client.loginPageURL {
                    Button("Mở trang đăng nhập Xiaomi (ngay trên máy này)") { openURL(url) }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(WP.cyan)
                        .multilineTextAlignment(.center)
                }
                if let error = client.errorText {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(WP.amber)
                        .multilineTextAlignment(.center)
                    Button("Thử lại") { client.start() }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(WP.cyan)
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LinearGradient(colors: [WP.panelTop, WP.bg],
                                       startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            .navigationTitle("Đăng nhập Xiaomi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") {
                        client.cancel()
                        dismiss()
                    }
                    .foregroundStyle(WP.cyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            client.onToken = { token, name in
                onToken(token, name)
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    dismiss()
                }
            }
            client.start()
        }
        .onDisappear {
            client.cancel()
            client.onToken = nil
        }
    }
}



// MARK: - Cài đặt củ sạc

private struct SettingsSheet: View {
    @ObservedObject var model: WebAppModel
    @ObservedObject var ble: BLEManager
    @Environment(\.dismiss) private var dismiss

    private let scenes: [(UInt8, String, String)] = [
        (1, "AI AUTO", "Tự động chia dòng"),
        (2, "APPLE FOCUS", "Ưu tiên Apple"),
        (3, "MAX PORT (ĐƠN)", "Dồn công suất 1 cổng"),
        (4, "BALANCED (ĐÔI)", "Cân bằng đa thiết bị")
    ]
    private let timeouts: [(UInt8, String)] = [
        (5, "1 phút"), (1, "5 phút"), (2, "10 phút"), (3, "30 phút"), (4, "Luôn bật")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        WebEyebrow(text: "CÀI ĐẶT CỦ SẠC")
                        Text("Chế độ sạc & màn hình")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(WP.text)
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(WP.muted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(WP.inner))
                            .overlay(Circle().stroke(WP.panelBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    WebEyebrow(text: "CHẾ ĐỘ SẠC (4 CHẾ ĐỘ)")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                        ForEach(scenes, id: \.0) { scene in
                            let active = currentScene == scene.0
                            Button { chooseScene(scene.0, scene.1) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(scene.1)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(active ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.text)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                    Text(scene.2)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(WP.muted)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 10)
                                .background(RoundedRectangle(cornerRadius: 10).fill(active ? Color(red: 0.059, green: 0.165, blue: 0.200) : WP.inner))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? Color(red: 0.106, green: 0.290, blue: 0.345) : WP.panelBorder, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    WebEyebrow(text: "TỰ TẮT MÀN HÌNH")
                    HStack(spacing: 6) {
                        ForEach(timeouts, id: \.0) { item in
                            let active = ble.screenTimeout == item.0
                            Button { chooseTimeout(item.0) } label: {
                                Text(item.1)
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(active ? Color(red: 0.561, green: 0.902, blue: 0.949) : WP.muted)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(active ? Color(red: 0.059, green: 0.165, blue: 0.200) : WP.inner))
                                    .overlay(Capsule().stroke(active ? Color(red: 0.106, green: 0.290, blue: 0.345) : WP.panelBorder, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    WebEyebrow(text: "CÔNG TẮC KHÁC")
                    switchRow("Tắt khi rảnh", isOn: ble.screenOffIdle ?? false) {
                        guard ble.isAuthenticated else { return }
                        let target = !(ble.screenOffIdle ?? false)
                        Task { @MainActor in _ = await ble.setBool(0x13, value: target) }
                        model.logLine("Cài đặt tắt khi rảnh → \(target)")
                    }
                    switchRow("Khóa xoay màn hình", isOn: ble.screenDirLock ?? false) {
                        guard ble.isAuthenticated else { return }
                        let target = !(ble.screenDirLock ?? false)
                        Task { @MainActor in _ = await ble.setBool(0x14, value: target) }
                        model.logLine("Cài đặt khóa xoay → \(target)")
                    }
                    switchRow("Sạc nhỏ giọt cổng A", isOn: ble.usbALowCurrent ?? false) {
                        guard ble.isAuthenticated else { return }
                        let target = !(ble.usbALowCurrent ?? false)
                        Task { @MainActor in _ = await ble.setBool(0x0F, value: target) }
                        model.logLine("Cài đặt nhỏ giọt A → \(target)")
                    }
                    switchRow("Thông báo khi tới giờ / đổi giai đoạn", isOn: model.notificationsEnabled) {
                        model.notificationsEnabled.toggle()
                        if model.notificationsEnabled { model.requestNotificationPermission() }
                        model.logLine("Thông báo → \(model.notificationsEnabled ? "bật" : "tắt")")
                    }
                }

                if !ble.isAuthenticated {
                    Text("Cần kết nối Bluetooth và xác thực MiOT để đọc/ghi cài đặt xuống củ sạc; chưa kết nối thì các nút chỉ đổi trên giao diện.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(WP.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(18)
        }
        .background(WP.bg.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var currentScene: UInt8 {
        ble.isAuthenticated ? (ble.selectedScene ?? model.sceneChoice) : model.sceneChoice
    }

    private func chooseScene(_ id: UInt8, _ title: String) {
        model.sceneChoice = id
        if ble.isAuthenticated {
            Task { @MainActor in _ = await ble.setScene(id) }
        }
        model.logLine("Chọn chế độ sạc → \(title)")
    }

    private func chooseTimeout(_ id: UInt8) {
        if ble.isAuthenticated {
            Task { @MainActor in _ = await ble.setScreenTimeout(id) }
        }
        model.logLine("Tự tắt màn hình → mã \(id)")
    }

    private func switchRow(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(WP.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer()
            WebSwitch(isOn: isOn, tint: WP.cyan, action: action)
        }
    }
}
