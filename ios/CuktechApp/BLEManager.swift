import Foundation
import Combine
import CoreBluetooth

struct BLECharacteristicInfo: Identifiable {
    let id: String
    let service: String
    let properties: String
}

struct NearbyDevice: Identifiable {
    let id: UUID
    let name: String
    let rssi: Int
    let peripheral: CBPeripheral?
    let isCharger: Bool
}

@MainActor
final class BLEManager: NSObject, ObservableObject {
    @Published var status = "Đang kiểm tra Bluetooth"
    @Published var isScanning = false
    @Published var devices: [NearbyDevice] = []
    @Published var connectedName: String?
    @Published var discovered: [BLECharacteristicInfo] = []
    @Published var latestPacket = "Chưa nhận dữ liệu"
    @Published var packetCount = 0
    @Published var isCuktechDevice = false
    @Published var firmwareVersion = "Chưa đọc"
    @Published var hasMiotService = false
    @Published private(set) var hasSavedDevice = UserDefaults.standard.string(forKey: BLEManager.savedPeripheralKey) != nil
    @Published var isAuthenticated = false
    @Published var needsToken = false
    @Published var hasToken = CuktechSecrets.loadToken() != nil
    @Published var portReadings: [Int: CuktechPortReading] = [:]
    @Published var totalWatts = 0.0
    @Published var portMask: UInt32?
    @Published var selectedScene: UInt8?
    @Published var screenTimeout: UInt8?
    @Published var screenOffIdle: Bool?
    @Published var screenDirLock: Bool?
    @Published var usbALowCurrent: Bool?
    @Published var portCountdowns: [Int: UInt16] = [:]
    @Published var portProtocols: [Int: CuktechPortProtocol] = [:]
    @Published var protocolStatus = "Chưa xác thực MiOT"

    private static let savedPeripheralKey = "cuktech.savedPeripheralUUID"
    private var central: CBCentralManager!
    private var connectedPeripheral: CBPeripheral?
    private var characteristics: [String: CBCharacteristic] = [:]
    private var reconnectTask: Task<Void, Never>?
    private var pollingTask: Task<Void, Never>?
    private var isConnecting = false
    private var userRequestedDisconnect = false
    private var isAutomaticReconnect = false
    private var notificationBuffers: [String: [Data]] = [:]
    private var notificationWaiters: [String: (token: UUID, continuation: CheckedContinuation<Data?, Never>)] = [:]
    private var sessionKeys: CuktechSessionKeys?
    private var sendCounter: UInt32 = 0
    private var deviceCounterHigh: UInt32 = 0
    private var lastDeviceCounterLow: UInt16 = 0
    private var miotSequence: UInt8 = 1
    private var commandInFlight = false
    private var characteristicRetryTask: Task<Void, Never>?
    private var pendingStatusAfterDisconnect: String?
    private var isReceivingCommandFragments = false
    private var propertyWaiters: [UInt16: (token: UUID, continuation: CheckedContinuation<UInt32?, Never>)] = [:]
    private var pendingPropertyValues: [UInt16: UInt32] = [:]

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func saveToken(hex: String) {
        let normalized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ":", with: "")
        guard normalized.count == 24, let token = Data(hexString: normalized), token.count == 12 else {
            status = "Token không hợp lệ · Cần đúng 24 ký tự hex"
            return
        }
        do {
            try CuktechSecrets.saveToken(token)
            needsToken = false
            hasToken = true
            if connectedPeripheral != nil && hasMiotService {
                Task { await authenticateAndStart() }
            }
        } catch {
            status = error.localizedDescription
        }
    }

    private func reconnectSavedDeviceIfPossible() {
        guard !userRequestedDisconnect,
              let rawID = UserDefaults.standard.string(forKey: Self.savedPeripheralKey),
              let id = UUID(uuidString: rawID),
              central.state == .poweredOn,
              connectedPeripheral == nil,
              !isConnecting else { return }
        isAutomaticReconnect = true
        status = "Đang tự kết nối CUKTECH đã lưu…"
        if let peripheral = central.retrievePeripherals(withIdentifiers: [id]).first {
            beginConnection(to: peripheral)
        } else {
            devices.removeAll()
            isScanning = true
            central.scanForPeripherals(withServices: nil,
                                       options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
            status = "Đang tìm lại CUKTECH đã lưu…"
        }
    }

    private func beginConnection(to peripheral: CBPeripheral) {
        central.stopScan()
        isScanning = false
        isConnecting = true
        discovered.removeAll()
        connectedPeripheral = peripheral
        peripheral.delegate = self
        status = isAutomaticReconnect ? "Đang kết nối lại…" : "Đang kết nối BLE…"
        central.connect(peripheral, options: nil)
    }

    func scan() {
        guard central.state == .poweredOn else {
            status = "Hãy bật Bluetooth và cấp quyền"
            return
        }
        userRequestedDisconnect = false
        devices.removeAll()
        isScanning = true
        status = "Đang tìm CUKTECH 10 Ultra…"
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard let self, self.isScanning else { return }
            self.central.stopScan()
            self.isScanning = false
            self.status = self.devices.isEmpty
                ? "Chưa thấy thiết bị · Đưa củ sạc lại gần iPhone"
                : "Tìm thấy thiết bị BLE · Chọn để kết nối"
        }
    }

    func connect(_ id: UUID) {
        guard let item = devices.first(where: { $0.id == id }), let peripheral = item.peripheral else { return }
        userRequestedDisconnect = false
        reconnectTask?.cancel()
        UserDefaults.standard.set(id.uuidString, forKey: Self.savedPeripheralKey)
        hasSavedDevice = true
        isAutomaticReconnect = false
        resetSession()
        beginConnection(to: peripheral)
    }

    func requestTokenUpdate() { needsToken = true }

    func reconnectSaved() {
        userRequestedDisconnect = false
        reconnectSavedDeviceIfPossible()
    }

    func disconnect() {
        userRequestedDisconnect = true
        reconnectTask?.cancel()
        pollingTask?.cancel()
        central.stopScan()
        isScanning = false
        if let peripheral = connectedPeripheral {
            central.cancelPeripheralConnection(peripheral)
        } else {
            isConnecting = false
            status = "Đã ngắt kết nối"
        }
    }

    private func resetSession() {
        sessionKeys = nil
        isAuthenticated = false
        portReadings.removeAll()
        totalWatts = 0
        portMask = nil
        characteristicRetryTask?.cancel()
        characteristicRetryTask = nil
        screenOffIdle = nil
        screenDirLock = nil
        usbALowCurrent = nil
        portCountdowns.removeAll()
        portProtocols.removeAll()
        characteristics.removeAll()
        notificationBuffers.removeAll()
        pendingPropertyValues.removeAll()
        for (_, waiter) in propertyWaiters { waiter.continuation.resume(returning: nil) }
        propertyWaiters.removeAll()
        for (_, waiter) in notificationWaiters { waiter.continuation.resume(returning: nil) }
        notificationWaiters.removeAll()
        protocolStatus = "Đang chờ xác thực"
    }

    private func scheduleReconnect() {
        guard !userRequestedDisconnect, hasSavedDevice else { return }
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, !Task.isCancelled else { return }
            self.reconnectSavedDeviceIfPossible()
        }
    }

    private func key(_ uuid: String) -> String { uuid.lowercased() }
    private nonisolated func canonical(_ uuid: CBUUID) -> String {
        let text = uuid.uuidString.lowercased()
        if text.count == 4 { return "0000\(text)-0000-1000-8000-00805f9b34fb" }
        if text.count == 8 { return "\(text)-0000-1000-8000-00805f9b34fb" }
        return text
    }
    private func characteristic(_ shortUUID: String) -> CBCharacteristic? {
        characteristics[key(CuktechMiot.uuid(shortUUID))]
    }

    private func write(_ shortUUID: String, _ data: Data) throws {
        guard let peripheral = connectedPeripheral,
              let characteristic = characteristic(shortUUID) else {
            throw CuktechCryptoError.invalidFrame
        }
        let type: CBCharacteristicWriteType = characteristic.properties.contains(.writeWithoutResponse)
            ? .withoutResponse : .withResponse
        peripheral.writeValue(data, for: characteristic, type: type)
    }

    private func notify(_ name: String, data: Data) {
        if let waiter = notificationWaiters.removeValue(forKey: name) {
            waiter.continuation.resume(returning: data)
        } else {
            var queue = notificationBuffers[name, default: []]
            if queue.count >= 100 { queue.removeFirst() }
            queue.append(data)
            notificationBuffers[name] = queue
        }
    }

    private func waitNotification(_ name: String, timeout: Double = 4) async -> Data? {
        if var queue = notificationBuffers[name], !queue.isEmpty {
            let first = queue.removeFirst()
            notificationBuffers[name] = queue
            return first
        }
        return await withCheckedContinuation { continuation in
            let token = UUID()
            notificationWaiters[name] = (token, continuation)
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(timeout))
                guard let self,
                      let pending = self.notificationWaiters[name],
                      pending.token == token else { return }
                self.notificationWaiters.removeValue(forKey: name)
                pending.continuation.resume(returning: nil)
            }
        }
    }

    private func subscribe(_ shortUUID: String) {
        guard let peripheral = connectedPeripheral, let c = characteristic(shortUUID) else { return }
        peripheral.setNotifyValue(true, for: c)
    }

    private func authenticateAndStart() async {
        guard !isAuthenticated else { return }
        guard let token = CuktechSecrets.loadToken() else {
            needsToken = false
            protocolStatus = "Đã kết nối BLE · Chức năng MiOT nâng cao đang khóa vì chưa xác thực"
            status = "Đã kết nối CUKTECH · Bỏ qua bước nhập token"
            return
        }
        guard characteristic("0010") != nil, characteristic("0019") != nil,
              characteristic("001A") != nil, characteristic("001B") != nil else {
            status = "Thiếu kênh xác thực MiOT · Không thể đăng nhập"
            return
        }
        var failureReason = "Xác thực thất bại"
        do {
            status = "Đang xác thực MiOT với CUKTECH…"
            notificationBuffers.removeAll()
            try write("0010", Data([0xA4]))
            guard let initResponse = await waitNotification("auth_data", timeout: 5), initResponse.count >= 3 else {
                throw CuktechCryptoError.invalidFrame
            }
            var initAck = initResponse
            initAck[2] = initAck[2] &+ 1
            try write("0019", initAck)

            var keyExchange = await waitNotification("auth_data", timeout: 6)
            if let candidate = keyExchange, candidate.count < 20, candidate.count >= 3, candidate[2] == 0x04 {
                keyExchange = await waitNotification("auth_data", timeout: 12)
            }
            guard let keyData = keyExchange, keyData.count >= 4 else {
                throw CuktechCryptoError.invalidFrame
            }
            let placeholder = Data([0x00, 0x00, 0x05, 0x01]) + Data(repeating: 0xF2, count: keyData.count - 4)
            try write("0019", placeholder)
            try await Task.sleep(for: .milliseconds(600))
            notificationBuffers["auth_data"] = []

            subscribe("0010")
            try await Task.sleep(for: .milliseconds(100))
            try write("0010", Data([0x24, 0x00, 0x00, 0x00]))

            let appRandom = Data((0..<16).map { _ in UInt8.random(in: 0...255) })
            try write("0019", Data([0x00, 0x00, 0x00, 0x0B, 0x01, 0x00]))
            guard await waitNotification("auth_data") == Data([0x00, 0x00, 0x01, 0x01]) else {
                throw CuktechCryptoError.invalidFrame
            }
            try write("0019", Data([0x01, 0x00]) + appRandom)
            guard await waitNotification("auth_data") == Data([0x00, 0x00, 0x01, 0x00]) else {
                throw CuktechCryptoError.invalidFrame
            }

            guard let deviceRandomRaw = await receiveAuthPayload(), deviceRandomRaw.count >= 16,
                  let deviceHMACRaw = await receiveAuthPayload(), deviceHMACRaw.count >= 32 else {
                throw CuktechCryptoError.invalidFrame
            }
            let deviceRandom = Data(deviceRandomRaw.prefix(16))
            let suppliedHMAC = Data(deviceHMACRaw.prefix(32))
            let keys = try CuktechSessionKeys(token: token, appRandom: appRandom, deviceRandom: deviceRandom)
            guard keys.verifyDevice(random: deviceRandom, appRandom: appRandom, supplied: suppliedHMAC) else {
                failureReason = "Sai mã token · HMAC của củ sạc không khớp"
                needsToken = true
                throw CuktechCryptoError.authenticationFailed
            }
            sessionKeys = keys

            try write("0019", Data([0x00, 0x00, 0x00, 0x0A, 0x01, 0x00]))
            guard await waitNotification("auth_data") == Data([0x00, 0x00, 0x01, 0x01]) else {
                throw CuktechCryptoError.invalidFrame
            }
            try write("0019", Data([0x01, 0x00]) + keys.appProof(appRandom: appRandom, deviceRandom: deviceRandom))
            _ = await waitNotification("auth_data", timeout: 3)

            var responseData: Data?
            let phaseDeadline = Date().addingTimeInterval(8)
            while Date() < phaseDeadline {
                guard let packet = await waitNotification("auth_data", timeout: 1) else { continue }
                if packet.count >= 3 && packet[2] == 0x0D {
                    try write("0019", Data([0x00, 0x00, 0x03, 0x00]))
                } else if packet.count >= 3 && packet[2] == 0x0C {
                    responseData = packet
                    try write("0019", Data([0x00, 0x00, 0x03, 0x00]))
                    try write("0019", Data([0x00, 0x00, 0x00, 0x0A, 0x01, 0x00]))
                } else if packet == Data([0x00, 0x00, 0x01, 0x01]) || packet == Data([0x00, 0x00, 0x01, 0x00]) {
                    break
                }
            }
            if let responseData, responseData.count > 3 {
                try write("0019", Data([0x01, 0x00, 0x0C]) + Data(responseData.dropFirst(3)))
                _ = await waitNotification("auth_data", timeout: 3)
            }

            guard let result = await waitNotification("auth_ctrl", timeout: 6), let code = result.first else {
                failureReason = "Củ sạc không trả kết quả xác thực"
                throw CuktechCryptoError.authenticationFailed
            }
            if code != 0x21 && code != 0x11 {
                failureReason = String(format: "Củ sạc từ chối xác thực · mã 0x%02X", code)
                if code == 0x23 || code == 0x12 { needsToken = true }
                throw CuktechCryptoError.authenticationFailed
            }
            isAuthenticated = true
            protocolStatus = "MiOT đã xác thực · AES-CCM hoạt động"
            status = "Đã xác thực CUKTECH · Đang đọc dữ liệu"
            sendCounter = 0
            deviceCounterHigh = 0
            lastDeviceCounterLow = 0
            await drainInitialNotifications()
            await refreshAllProperties()
            startPolling()
        } catch {
            sessionKeys = nil
            isAuthenticated = false
            protocolStatus = failureReason
            status = "Không xác thực được MiOT: \(error.localizedDescription)"
        }
    }

    private func receiveAuthPayload() async -> Data? {
        guard let packet = await waitNotification("auth_data", timeout: 5), packet.count >= 4 else { return nil }
        if packet[2] == 0x02 {
            try? write("0019", Data([0x00, 0x00, 0x03, 0x00]))
            return Data(packet.dropFirst(4))
        }
        if packet[2] == 0x00, packet.count >= 6 {
            let count = min(Int(packet[4]) | (Int(packet[5]) << 8), 100)
            try? write("0019", Data([0x00, 0x00, 0x01, 0x01]))
            var payload = Data()
            for _ in 0..<count {
                guard let frame = await waitNotification("auth_data", timeout: 4), frame.count >= 2 else { break }
                payload.append(contentsOf: frame.dropFirst(2))
            }
            try? write("0019", Data([0x00, 0x00, 0x01, 0x00]))
            return payload
        }
        return nil
    }

    private func drainInitialNotifications() async {
        for packet in notificationBuffers["cmd_recv"] ?? [] {
            await processCommandNotification(packet)
        }
        notificationBuffers["cmd_recv"] = []
    }

    private func startPolling() {
        pollingTask?.cancel()
        pollingTask = Task { [weak self] in
            var cycle = 0
            while !Task.isCancelled {
                guard let self, self.isAuthenticated else { break }
                _ = await self.getProperty(3)
                _ = await self.getProperty(4)
                if cycle % 2 == 0 {
                    _ = await self.getProperty(1)
                    _ = await self.getProperty(2)
                }
                cycle += 1
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    private func refreshAllProperties() async {
        for piid in [1, 2, 3, 4, 5, 6, 16, 17, 18, 0x0F, 0x13, 0x14, 9, 10, 11, 12] {
            _ = await getProperty(UInt16(piid))
        }
    }

    private func getProperty(_ piid: UInt16) async -> UInt32? {
        guard isAuthenticated, let keys = sessionKeys else { return nil }
        while commandInFlight { try? await Task.sleep(for: .milliseconds(40)) }
        commandInFlight = true
        defer { commandInFlight = false }
        let sequence = miotSequence
        miotSequence &+= 1
        let frame = buildMiotFrame(sequence: sequence, piid: piid, value: nil)
        notificationBuffers["cmd_send"] = []
        do {
            let counter = sendCounter
            let encrypted = try keys.encrypt(frame, counter: counter)
            let counterPrefix = Data([UInt8(counter & 0xff), UInt8((counter >> 8) & 0xff)])
            try write("001A", Data([0x00, 0x00, 0x00, 0x00, 0x01, 0x00]))
            guard await waitNotification("cmd_send", timeout: 4) == Data([0x00, 0x00, 0x01, 0x01]) else { return nil }
            try write("001A", Data([0x01, 0x00]) + counterPrefix + encrypted)
            sendCounter &+= 1
            guard await waitNotification("cmd_send", timeout: 4) == Data([0x00, 0x00, 0x01, 0x00]) else { return nil }
            if let value = pendingPropertyValues.removeValue(forKey: piid) { return value }
            return await withCheckedContinuation { continuation in
                let token = UUID()
                propertyWaiters[piid] = (token, continuation)
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(5))
                    guard let self, let waiter = self.propertyWaiters[piid], waiter.token == token else { return }
                    self.propertyWaiters.removeValue(forKey: piid)
                    waiter.continuation.resume(returning: nil)
                }
            }
        } catch {
            return nil
        }
    }

    private func setProperty(_ piid: UInt16, value: UInt32,
                             typeOverride: UInt16? = nil, lengthOverride: Int? = nil) async -> Bool {
        guard isAuthenticated, let keys = sessionKeys else { return false }
        while commandInFlight { try? await Task.sleep(for: .milliseconds(40)) }
        commandInFlight = true
        defer { commandInFlight = false }
        let sequence = miotSequence
        miotSequence &+= 1
        let frame = buildMiotFrame(sequence: sequence, piid: piid, value: value,
                                   typeOverride: typeOverride, lengthOverride: lengthOverride)
        pendingPropertyValues.removeValue(forKey: piid)
        notificationBuffers["cmd_send"] = []
        do {
            let counter = sendCounter
            let encrypted = try keys.encrypt(frame, counter: counter)
            let counterPrefix = Data([UInt8(counter & 0xff), UInt8((counter >> 8) & 0xff)])
            try write("001A", Data([0x00, 0x00, 0x00, 0x00, 0x01, 0x00]))
            guard await waitNotification("cmd_send", timeout: 4) == Data([0x00, 0x00, 0x01, 0x01]) else { return false }
            try write("001A", Data([0x01, 0x00]) + counterPrefix + encrypted)
            sendCounter &+= 1
            guard await waitNotification("cmd_send", timeout: 4) == Data([0x00, 0x00, 0x01, 0x00]) else { return false }
            try? await Task.sleep(for: .milliseconds(250))
            return true
        } catch {
            return false
        }
    }

    private func verifyValue(_ piid: UInt16, expected: UInt32) async -> Bool {
        for attempt in 0..<4 {
            try? await Task.sleep(for: .milliseconds(attempt == 0 ? 150 : 450))
            pendingPropertyValues.removeValue(forKey: piid)
            if let value = await getProperty(piid), value == expected { return true }
        }
        return false
    }

    private func buildMiotFrame(sequence: UInt8, piid: UInt16, value: UInt32?,
                                typeOverride: UInt16? = nil, lengthOverride: Int? = nil) -> Data {
        let bytes: Data
        let type: UInt16
        let opcode: UInt8
        if let value {
            opcode = 0x00
            if let typeOverride, let lengthOverride {
                type = typeOverride
                let raw: [UInt8] = (0..<lengthOverride).map { UInt8((value >> UInt32(8 * $0)) & 0xFF) }
                bytes = Data(raw)
            } else if value <= 0xFF {
                bytes = Data([UInt8(value)])
                type = 1
            } else {
                bytes = value.littleEndianData
                type = 5
            }
        } else {
            opcode = 0x02
            bytes = Data([0])
            type = 1
        }
        let tl = (type << 12) | UInt16(bytes.count)
        let total = 11 + bytes.count
        return Data([UInt8(total), 0x20, sequence, 0x00, opcode, 0x01, 0x02,
                     UInt8(piid & 0xff), UInt8((piid >> 8) & 0xff),
                     UInt8(tl & 0xff), UInt8((tl >> 8) & 0xff)]) + bytes
    }

    private func processCommandNotification(_ packet: Data) async {
        guard packet.count >= 4, let keys = sessionKeys else { return }
        var encryptedPayload = Data()
        if packet[2] == 0x02 {
            try? write("001B", Data([0x00, 0x00, 0x03, 0x00]))
            encryptedPayload = Data(packet.dropFirst(4))
        } else if packet[2] == 0x00, packet.count >= 6 {
            let frameCount = min(Int(packet[4]) | (Int(packet[5]) << 8), 100)
            try? write("001B", Data([0x00, 0x00, 0x01, 0x01]))
            isReceivingCommandFragments = true
            for _ in 0..<frameCount {
                guard let fragment = await waitNotification("cmd_recv", timeout: 3), fragment.count >= 2 else { break }
                encryptedPayload.append(contentsOf: fragment.dropFirst(2))
            }
            isReceivingCommandFragments = false
            try? write("001B", Data([0x00, 0x00, 0x01, 0x00]))
        } else {
            return
        }
        guard encryptedPayload.count >= 6 else { return }
        let low = UInt16(encryptedPayload[0]) | (UInt16(encryptedPayload[1]) << 8)
        if low < lastDeviceCounterLow && (lastDeviceCounterLow - low) > 32768 { deviceCounterHigh &+= 1 }
        lastDeviceCounterLow = low
        let counter = (deviceCounterHigh << 16) | UInt32(low)
        do {
            let plain = try keys.decrypt(Data(encryptedPayload.dropFirst(2)), counter: counter)
            packetCount += 1
            latestPacket = plain.map { String(format: "%02X", $0) }.joined(separator: " ")
            guard plain.count >= 11, plain[1] == 0x20 else { return }
            let opcode = plain[4]
            let siid = plain[6]
            let piid = UInt16(plain[7]) | (UInt16(plain[8]) << 8)
            guard siid == 2 else { return }
            let valueBytes: Data
            if opcode == 0x03 {
                guard plain.count >= 13 else { return }
                let length = Int(plain[11])
                if length > 0, plain.count >= 13 + length {
                    valueBytes = Data(plain[13..<(13 + length)])
                } else if plain.count > 13 {
                    valueBytes = Data(plain[13..<plain.count])
                } else {
                    return
                }
            } else if opcode == 0x04 {
                if plain.count >= 11, Int(plain[9]) > 0, plain.count >= 11 + Int(plain[9]) {
                    valueBytes = Data(plain[11..<(11 + Int(plain[9]))])
                } else if plain.count >= 13, Int(plain[11]) > 0, plain.count >= 13 + Int(plain[11]) {
                    valueBytes = Data(plain[13..<(13 + Int(plain[11]))])
                } else {
                    return
                }
            } else {
                return
            }
            guard !valueBytes.isEmpty else { return }
            let value = valueBytes.enumerated().reduce(UInt32(0)) {
                $0 | (UInt32($1.element) << ($1.offset * 8))
            }
            if opcode == 0x03, let waiter = propertyWaiters.removeValue(forKey: piid) {
                waiter.continuation.resume(returning: value)
            } else if opcode == 0x03 {
                pendingPropertyValues[piid] = value
            }
            if opcode == 0x03 || opcode == 0x04 {
                applyProperty(piid: piid, bytes: valueBytes, value: value)
            }
        } catch {
            status = "Gói mã hóa không hợp lệ · Đang đồng bộ lại"
        }
    }

    private func applyProperty(piid: UInt16, bytes: Data, value: UInt32) {
        switch piid {
        case 1...4:
            let raw = Array(bytes)
            if let reading = CuktechPortReading.decode(raw, port: Int(piid)) {
                portReadings[Int(piid)] = reading
                totalWatts = portReadings.values.reduce(0) { $0 + $1.watts }
            }
        case 5: selectedScene = UInt8(truncatingIfNeeded: value)
        case 6: screenTimeout = UInt8(truncatingIfNeeded: value)
        case 9...12: portCountdowns[Int(piid) - 8] = UInt16(truncatingIfNeeded: value)
        case 17...18:
            let pair = CuktechPortProtocol.pair(from: value)
            portProtocols[piid == 17 ? 1 : 3] = pair.first
            portProtocols[piid == 17 ? 2 : 4] = pair.second
        case 16: portMask = value
        case 0x0F: usbALowCurrent = value != 0
        case 0x13: screenOffIdle = value != 0
        case 0x14: screenDirLock = value != 0
        default: break
        }
    }

    func setPort(_ port: Int, enabled: Bool) async -> Bool {
        guard (1...4).contains(port) else { return false }
        var baseline: UInt32?
        for attempt in 0..<3 {
            if attempt > 0 { try? await Task.sleep(for: .milliseconds(350)) }
            pendingPropertyValues.removeValue(forKey: 16)
            if let value = await getProperty(16) {
                baseline = value
                break
            }
            status = "Không đọc được trạng thái các cổng · Đã hủy lệnh để bảo vệ cổng khác"
        }
        guard let current = baseline else { return false }
        let bit = UInt32(1 << (port - 1))
        let updated = enabled ? (current | bit) : (current & ~bit)
        guard await setProperty(16, value: updated),
              await verifyValue(16, expected: updated) else {
            status = "Chưa xác minh được trạng thái sau lệnh · Không báo thành công"
            return false
        }
        portMask = updated
        return true
    }

    func setScene(_ scene: UInt8) async -> Bool {
        guard await setProperty(5, value: UInt32(scene)),
              await verifyValue(5, expected: UInt32(scene)) else { return false }
        selectedScene = scene
        return true
    }

    func setScreenTimeout(_ timeout: UInt8) async -> Bool {
        guard await setProperty(6, value: UInt32(timeout)),
              await verifyValue(6, expected: UInt32(timeout)) else { return false }
        screenTimeout = timeout
        return true
    }

    func setBool(_ piid: UInt16, value: Bool) async -> Bool {
        let raw: UInt32 = value ? 1 : 0
        guard await setProperty(piid, value: raw),
              await verifyValue(piid, expected: raw) else { return false }
        switch piid {
        case 0x0F: usbALowCurrent = value
        case 0x13: screenOffIdle = value
        case 0x14: screenDirLock = value
        default: break
        }
        return true
    }

    func setPortCountdown(_ port: Int, minutes: Int) async -> Bool {
        guard (1...4).contains(port) else { return false }
        let clamped = max(0, min(1440, minutes))
        let piid = UInt16(8 + port)
        guard await setProperty(piid, value: UInt32(clamped), typeOverride: 3, lengthOverride: 2),
              await verifyValue(piid, expected: UInt32(clamped)) else { return false }
        portCountdowns[port] = UInt16(clamped)
        return true
    }
}

extension BLEManager: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            switch central.state {
            case .poweredOn:
                status = "Bluetooth sẵn sàng"
                reconnectSavedDeviceIfPossible()
            case .poweredOff:
                status = "Bluetooth đang tắt"
                isConnecting = false
            case .unauthorized:
                status = "Chưa cấp quyền Bluetooth"
            case .unsupported:
                status = "iPhone không hỗ trợ BLE"
            default:
                status = "Đang kiểm tra Bluetooth"
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let serviceData = advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data]
        let beacon = serviceData?[CuktechMiot.serviceUUID]
        let advertisedName = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
        let lowerName = (advertisedName ?? "").lowercased()
        let nameLooksLikeCharger = lowerName.contains("cuktech") || lowerName.contains("njcuk") || lowerName.contains("ad1204")
        let isCharger = beacon.flatMap { Self.productId(fromBeacon: $0) } == 0x660E || nameLooksLikeCharger
        let name: String
        if isCharger {
            name = "CUKTECH 10 Ultra"
        } else if let advertisedName, !advertisedName.isEmpty {
            name = advertisedName
        } else {
            name = "Thiết bị BLE"
        }
        let item = NearbyDevice(id: peripheral.identifier, name: name, rssi: RSSI.intValue,
                                peripheral: peripheral, isCharger: isCharger)
        Task { @MainActor in
            if let saved = UserDefaults.standard.string(forKey: Self.savedPeripheralKey),
               peripheral.identifier.uuidString == saved,
               !userRequestedDisconnect, connectedPeripheral == nil, !isConnecting {
                isAutomaticReconnect = true
                beginConnection(to: peripheral)
                return
            }
            if let index = devices.firstIndex(where: { $0.id == item.id }) {
                let old = devices[index]
                if old.name == item.name && old.isCharger == item.isCharger && abs(old.rssi - item.rssi) < 4 { return }
                devices[index] = item
            } else {
                devices.append(item)
            }
            devices.sort { first, second in
                let firstRank = discoveryRank(first)
                let secondRank = discoveryRank(second)
                if firstRank != secondRank { return firstRank > secondRank }
                return first.rssi > second.rssi
            }
        }
    }

    private func discoveryRank(_ device: NearbyDevice) -> Int {
        if device.isCharger { return 3 }
        let lower = device.name.lowercased()
        if lower.contains("cuktech") || lower.contains("ad1204") || lower.contains("njcuk") { return 2 }
        return device.name == "Thiết bị BLE" ? 0 : 1
    }

    private nonisolated static func productId(fromBeacon payload: Data) -> Int? {
        let bytes = [UInt8](payload.prefix(4))
        guard bytes.count >= 4 else { return nil }
        return Int(bytes[2]) | (Int(bytes[3]) << 8)
    }

    private func forgetSavedDevice() {
        UserDefaults.standard.removeObject(forKey: Self.savedPeripheralKey)
        hasSavedDevice = false
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            isConnecting = false
            connectedPeripheral = peripheral
            peripheral.delegate = self
            let known = devices.first(where: { $0.id == peripheral.identifier })
            connectedName = known?.isCharger == true ? "CUKTECH 10 Ultra" : (peripheral.name ?? "CUKTECH 10 Ultra")
            status = isAutomaticReconnect ? "Đã tự kết nối · Đang xác minh…" : "Đã kết nối · Đang xác minh…"
            isAutomaticReconnect = false
            peripheral.discoverServices(nil)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in
            isConnecting = false
            connectedPeripheral = nil
            status = "Chưa kết nối được · Sẽ tự thử lại"
            scheduleReconnect()
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in
            isConnecting = false
            connectedPeripheral = nil
            connectedName = nil
            resetSession()
            if let message = pendingStatusAfterDisconnect {
                pendingStatusAfterDisconnect = nil
                status = message
            } else if userRequestedDisconnect {
                status = "Đã ngắt kết nối"
            } else {
                status = "Mất kết nối · Đang tự kết nối lại…"
                scheduleReconnect()
            }
        }
    }
}

extension BLEManager: CBPeripheralDelegate {
    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        Task { @MainActor in
            if let error {
                status = "Không đọc được dịch vụ BLE: \(error.localizedDescription)"
                return
            }
            let services = peripheral.services ?? []
            hasMiotService = services.contains { $0.uuid == CuktechMiot.serviceUUID }
            isCuktechDevice = hasMiotService
            status = hasMiotService
                ? "Đã nhận diện dịch vụ Xiaomi MiOT FE95"
                : "Đã kết nối · Không thấy dịch vụ FE95, đang đọc các đặc trưng…"
            for service in services {
                peripheral.discoverCharacteristics(nil, for: service)
            }
            scheduleCharacteristicRetry(peripheral: peripheral)
        }
    }

    private func scheduleCharacteristicRetry(peripheral: CBPeripheral) {
        characteristicRetryTask?.cancel()
        characteristicRetryTask = Task { [weak self] in
            for _ in 0..<5 {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard let self, !Task.isCancelled else { return }
                if self.hasMiotChannels { return }
                guard self.connectedPeripheral === peripheral else { return }
                if self.status.hasPrefix("Đã nhận diện dịch vụ Xiaomi MiOT FE95")
                    || self.status.hasPrefix("Đã kết nối · Không thấy dịch vụ FE95")
                    || self.status.hasPrefix("Đang đọc lại đặc trưng MiOT") {
                    self.status = "Đang đọc lại đặc trưng MiOT…"
                }
                for service in peripheral.services ?? [] {
                    peripheral.discoverCharacteristics(nil, for: service)
                }
            }
            guard let self, !Task.isCancelled else { return }
            guard !self.hasMiotChannels else { return }
            guard self.connectedPeripheral === peripheral else { return }
            self.pendingStatusAfterDisconnect = "Thiết bị này không có kênh MiOT của củ sạc (chỉ thấy \(self.discovered.count) đặc trưng). Hãy xem Chi tiết Bluetooth bên dưới rồi chọn lại CUKTECH 10 Ultra."
            self.forgetSavedDevice()
            self.userRequestedDisconnect = true
            if let connected = self.connectedPeripheral { self.central.cancelPeripheralConnection(connected) }
        }
    }

    private var hasMiotChannels: Bool {
        characteristic("0019") != nil && characteristic("001A") != nil && characteristic("001B") != nil
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        Task { @MainActor in
            if let error {
                status = "Lỗi đọc đặc trưng BLE: \(error.localizedDescription)"
                return
            }
            for c in service.characteristics ?? [] {
                characteristics[canonical(c.uuid)] = c
                let p = c.properties
                var flags: [String] = []
                if p.contains(.read) { flags.append("Read") }
                if p.contains(.write) || p.contains(.writeWithoutResponse) { flags.append("Write") }
                if p.contains(.notify) || p.contains(.indicate) { flags.append("Notify") }
                discovered.append(BLECharacteristicInfo(id: c.uuid.uuidString, service: service.uuid.uuidString,
                    properties: flags.isEmpty ? "—" : flags.joined(separator: " · ")))
                if c.uuid == CuktechMiot.firmwareUUID && p.contains(.read) { peripheral.readValue(for: c) }
            }
            if characteristic("001B") != nil && characteristic("001A") != nil && characteristic("0019") != nil {
                subscribe("001B")
                subscribe("001A")
                subscribe("0019")
                if CuktechSecrets.loadToken() == nil {
                    needsToken = false
                    protocolStatus = "BLE đã kết nối · Dữ liệu và điều khiển nâng cao cần xác thực MiOT"
                    status = "Đã kết nối CUKTECH · Bỏ qua bước nhập token"
                } else {
                    status = "Đã thấy kênh MiOT · Đang chuẩn bị xác thực"
                    Task { try? await Task.sleep(for: .milliseconds(500)); await authenticateAndStart() }
                }
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        let data = characteristic.value ?? Data()
        let uuid = canonical(characteristic.uuid)
        Task { @MainActor in
            guard error == nil else { return }
            if characteristic.uuid == CuktechMiot.firmwareUUID {
                let firmware = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .controlCharacters)
                if let firmware, !firmware.isEmpty { firmwareVersion = firmware }
            }
            if uuid == CuktechMiot.uuid("0019") { notify("auth_data", data: data) }
            else if uuid == CuktechMiot.uuid("0010") { notify("auth_ctrl", data: data) }
            else if uuid == CuktechMiot.uuid("001A") { notify("cmd_send", data: data) }
            else if uuid == CuktechMiot.uuid("001B") {
                if isAuthenticated && !isReceivingCommandFragments { await processCommandNotification(data) }
                else { notify("cmd_recv", data: data) }
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        Task { @MainActor in
            if let error { status = "Không bật được Notify: \(error.localizedDescription)" }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        Task { @MainActor in
            if let error { status = "Lỗi gửi lệnh BLE: \(error.localizedDescription)" }
        }
    }
}

private extension Data {
    init?(hexString: String) {
        guard hexString.count.isMultiple(of: 2) else { return nil }
        var result = Data()
        var index = hexString.startIndex
        while index < hexString.endIndex {
            let next = hexString.index(index, offsetBy: 2)
            guard let byte = UInt8(hexString[index..<next], radix: 16) else { return nil }
            result.append(byte)
            index = next
        }
        self = result
    }
}

private extension UInt32 {
    var littleEndianData: Data {
        var value = littleEndian
        return Swift.withUnsafeBytes(of: &value) { Data($0) }
    }
}
