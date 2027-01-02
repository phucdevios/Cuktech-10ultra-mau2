import Foundation
import CryptoKit
import UIKit

struct XiaomiCloudDevice: Equatable {
    let did: String
    let name: String
    let model: String
    let mac: String
    let token: String

    var hasCuktechToken: Bool { Self.isToken(token) }

    static func isToken(_ value: String) -> Bool {
        value.count == 24 && value.allSatisfy { $0.isHexDigit }
    }

    var isCuktech: Bool {
        let haystack = (name + " " + model).lowercased()
        return haystack.contains("cuktech") || haystack.contains("ad1204")
            || haystack.contains("10 ultra") || haystack.contains("10ultra")
    }
}

enum XiaomiCloudError: LocalizedError {
    case badResponse
    case qrExpired
    case noToken
    case network(String)

    var errorDescription: String? {
        switch self {
        case .badResponse: return "Xiaomi trả về dữ liệu không hợp lệ."
        case .qrExpired: return "Mã QR đã hết hạn, bấm Thử lại để lấy mã mới."
        case .noToken: return "Đăng nhập được nhưng không thấy củ sạc CUKTECH có mã token trong tài khoản. Kiểm tra củ sạc đã thêm vào Mi Home chưa."
        case .network(let detail): return "Lỗi mạng: \(detail)"
        }
    }
}

final class XiaomiCookieCollector: NSObject, URLSessionTaskDelegate {
    private(set) var values: [String: String] = [:]

    func reset() {
        values.removeAll()
    }

    func collect(from response: HTTPURLResponse) {
        var fields: [String: String] = [:]
        for (key, value) in response.allHeaderFields {
            if let key = key as? String, let value = value as? String { fields[key] = value }
        }
        guard let url = response.url else { return }
        for cookie in HTTPCookie.cookies(withResponseHeaderFields: fields, for: url) {
            values[cookie.name] = cookie.value
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        collect(from: response)
        completionHandler(request)
    }
}

@MainActor
final class XiaomiCloudClient: ObservableObject {
    @Published private(set) var status = "Đang chuẩn bị đăng nhập…"
    @Published private(set) var errorText: String?
    @Published private(set) var qrImage: UIImage?
    @Published private(set) var loginPageURL: URL?

    var onToken: ((String, String) -> Void)?

    private let session: URLSession
    private let cookies: XiaomiCookieCollector
    private var task: Task<Void, Never>?
    private var ssecurity = ""
    private var serviceToken = ""
    private var userId = ""
    private var longPollURL: URL?
    private var locationURL: URL?
    private var loginTimeout: TimeInterval = 300

    private static let servers = ["sg", "de", "cn", "us", "ru", "tw", "in", "i2"]

    init() {
        let agent = "Android-7.1.1-1.0.0-ONEPLUS A3010-136-\(Self.randomString(11)) MIIO/\(Self.randomString(6))"
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 420
        configuration.httpAdditionalHeaders = ["User-Agent": agent]
        let collector = XiaomiCookieCollector()
        cookies = collector
        session = URLSession(configuration: configuration, delegate: collector, delegateQueue: nil)
    }

    func start() {
        task?.cancel()
        errorText = nil
        qrImage = nil
        loginPageURL = nil
        longPollURL = nil
        locationURL = nil
        ssecurity = ""
        serviceToken = ""
        userId = ""
        cookies.reset()
        status = "Đang lấy mã QR đăng nhập Xiaomi…"
        task = Task { [weak self] in
            await self?.run()
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    private func run() async {
        do {
            while !Task.isCancelled {
                try await requestQrCode()
                do {
                    try await waitForConfirmation()
                    break
                } catch XiaomiCloudError.qrExpired {
                    guard !Task.isCancelled else { return }
                    status = "Mã QR cũ đã hết hạn, đang lấy mã QR mới…"
                }
            }
            guard !Task.isCancelled else { return }
            status = "Đã đăng nhập Xiaomi, đang lấy mã token của củ sạc…"
            try await fetchServiceToken()
            let device = try await findCuktechDevice()
            guard !Task.isCancelled else { return }
            let label = device.name.isEmpty ? "củ sạc" : device.name
            status = "Đã lấy được mã token của \(label)."
            onToken?(device.token, device.name)
        } catch let error as XiaomiCloudError {
            guard !Task.isCancelled else { return }
            errorText = error.errorDescription
            status = "Đăng nhập chưa xong"
        } catch {
            guard !Task.isCancelled else { return }
            errorText = error.localizedDescription
            status = "Đăng nhập chưa xong"
        }
    }

    private func requestQrCode() async throws {
        let millis = Int(Date().timeIntervalSince1970 * 1000)
        let pairs: [(String, String)] = [
            ("_qrsize", "480"),
            ("qs", "%3Fsid%3Dxiaomiio%26_json%3Dtrue"),
            ("callback", "https://sts.api.io.mi.com/sts"),
            ("_hasLogo", "false"),
            ("sid", "xiaomiio"),
            ("serviceParam", ""),
            ("_locale", "en_GB"),
            ("_dc", "\(millis)")
        ]
        guard let url = URL(string: "https://account.xiaomi.com/longPolling/loginUrl?" + Self.query(pairs)) else {
            throw XiaomiCloudError.badResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let text = String(data: data, encoding: .utf8) else {
            throw XiaomiCloudError.network("Không lấy được mã QR")
        }
        let payload = try Self.json(text)
        guard let qrString = payload["qr"] as? String,
              let lpString = payload["lp"] as? String,
              let loginString = payload["loginUrl"] as? String,
              let qrURL = URL(string: qrString),
              let lpURL = URL(string: lpString) else {
            throw XiaomiCloudError.badResponse
        }
        longPollURL = lpURL
        loginPageURL = URL(string: loginString)
        if let timeout = payload["timeout"] as? Double, timeout > 0 { loginTimeout = timeout }
        let (imageData, _) = try await session.data(from: qrURL)
        qrImage = UIImage(data: imageData)
        status = "Quét mã QR này bằng ứng dụng Mi Home trên điện thoại khác (cùng tài khoản Xiaomi), hoặc bấm nút bên dưới để đăng nhập ngay trên máy này."
    }

    private func waitForConfirmation() async throws {
        guard let lpURL = longPollURL else { throw XiaomiCloudError.badResponse }
        var attemptsLeft = max(3, Int(loginTimeout / 12))
        while attemptsLeft > 0 {
            try Task.checkCancellation()
            var request = URLRequest(url: lpURL)
            request.httpMethod = "GET"
            request.timeoutInterval = 12
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else { continue }
                if http.statusCode == 200, let text = String(data: data, encoding: .utf8) {
                    let payload = (try? Self.json(text)) ?? [:]
                    if let ssecurity = payload["ssecurity"] as? String, !ssecurity.isEmpty,
                       let location = payload["location"] as? String {
                        self.ssecurity = ssecurity
                        if let uid = payload["userId"] { self.userId = "\(uid)" }
                        self.locationURL = URL(string: location)
                        return
                    }
                    throw XiaomiCloudError.qrExpired
                }
                attemptsLeft -= 1
            } catch let error as URLError {
                if Task.isCancelled { throw CancellationError() }
                if error.code == .timedOut {
                    attemptsLeft -= 1
                } else {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                }
            }
        }
        throw XiaomiCloudError.qrExpired
    }

    private func fetchServiceToken() async throws {
        guard let location = locationURL else { throw XiaomiCloudError.badResponse }
        var request = URLRequest(url: location)
        request.httpMethod = "GET"
        let (_, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse {
            cookies.collect(from: http)
        }
        if let token = cookies.values["serviceToken"] { serviceToken = token }
        if userId.isEmpty, let uid = cookies.values["userId"] { userId = uid }
        guard !serviceToken.isEmpty else { throw XiaomiCloudError.badResponse }
    }

    private func findCuktechDevice() async throws -> XiaomiCloudDevice {
        var candidates: [XiaomiCloudDevice] = []
        for server in Self.servers {
            try Task.checkCancellation()
            let base = server == "cn" ? "https://api.io.mi.com/app" : "https://\(server).api.io.mi.com/app"
            guard let homes = try? await apiCall(
                base: base, path: "/v2/homeroom/gethome",
                data: #"{"fg": true, "fetch_share": true, "fetch_share_dev": true, "limit": 300, "app_ver": 7}"#
            ) else { continue }
            let homelist = ((homes["result"] as? [String: Any])?["homelist"] as? [[String: Any]]) ?? []
            var foundOnServer: [XiaomiCloudDevice] = []
            for home in homelist {
                guard let homeId = Self.intValue(home["id"]) else { continue }
                guard let ownerId = Self.intValue(home["uid"]) ?? Int(userId) else { continue }
                let data = "{\"home_owner\": \(ownerId), \"home_id\": \(homeId), \"limit\": 200, \"get_split_device\": true, \"support_smart_home\": true}"
                guard let list = try? await apiCall(base: base, path: "/v2/home/home_device_list", data: data) else { continue }
                let result = list["result"] as? [String: Any]
                let devices = (result?["device_info"] as? [[String: Any]]) ?? []
                for raw in devices {
                    let did = Self.stringValue(raw["did"])
                    let name = Self.stringValue(raw["name"])
                    let model = Self.stringValue(raw["model"])
                    let mac = Self.stringValue(raw["mac"])
                    var device = XiaomiCloudDevice(did: did, name: name, model: model, mac: mac,
                                                   token: Self.stringValue(raw["token"]))
                    if device.isCuktech, !device.hasCuktechToken, !did.isEmpty,
                       let beaconKey = await fetchBeaconKey(base: base, did: did) {
                        device = XiaomiCloudDevice(did: did, name: name, model: model, mac: mac, token: beaconKey)
                    }
                    if device.hasCuktechToken { foundOnServer.append(device) }
                }
            }
            if let match = foundOnServer.first(where: { $0.isCuktech }) { return match }
            candidates.append(contentsOf: foundOnServer)
        }
        if let match = candidates.first(where: { $0.isCuktech }) { return match }
        if let first = candidates.first { return first }
        throw XiaomiCloudError.noToken
    }

    private func fetchBeaconKey(base: String, did: String) async -> String? {
        let data = "{\"did\":\"\(did)\",\"pdid\":1}"
        guard let response = try? await apiCall(base: base, path: "/v2/device/blt_get_beaconkey", data: data),
              let result = response["result"] as? [String: Any] else { return nil }
        let key = Self.stringValue(result["beaconkey"]).isEmpty
            ? Self.stringValue(result["key"])
            : Self.stringValue(result["beaconkey"])
        return XiaomiCloudDevice.isToken(key) ? key : nil
    }

    private func apiCall(base: String, path: String, data: String) async throws -> [String: Any] {
        let urlString = base + path
        let millis = Int(Date().timeIntervalSince1970 * 1000)
        let nonce = Self.makeNonce(millis: millis)
        let signedNonce = Self.signedNonce(ssecurity: ssecurity, nonce: nonce)
        var pairs: [(String, String)] = [("data", data)]
        let hash = Self.encSignature(url: urlString, signedNonce: signedNonce, params: pairs)
        pairs.append(("rc4_hash__", hash))
        pairs = pairs.map { ($0.0, Self.rc4Encrypt(password: signedNonce, payload: $0.1)) }
        let signature = Self.encSignature(url: urlString, signedNonce: signedNonce, params: pairs)
        pairs.append(("signature", signature))
        pairs.append(("ssecurity", ssecurity))
        pairs.append(("_nonce", nonce))
        guard let url = URL(string: urlString + "?" + Self.query(pairs)) else {
            throw XiaomiCloudError.badResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("PROTOCAL-HTTP2", forHTTPHeaderField: "x-xiaomi-protocal-flag-cli")
        request.setValue("ENCRYPT-RC4", forHTTPHeaderField: "MIOT-ENCRYPT-ALGORITHM")
        request.setValue(cookieHeader(), forHTTPHeaderField: "Cookie")
        request.httpBody = Data()
        let (responseData, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let text = String(data: responseData, encoding: .utf8) else {
            throw XiaomiCloudError.network("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        }
        let decrypted = Self.rc4Decrypt(password: signedNonce, payload: text)
        guard let json = try JSONSerialization.jsonObject(with: decrypted) as? [String: Any] else {
            throw XiaomiCloudError.badResponse
        }
        return json
    }

    private func cookieHeader() -> String {
        [
            "userId=\(userId)",
            "yetAnotherServiceToken=\(serviceToken)",
            "serviceToken=\(serviceToken)",
            "locale=en_GB",
            "timezone=GMT+02:00",
            "is_daylight=1",
            "dst_offset=3600000",
            "channel=MI_APP_STORE"
        ].joined(separator: "; ")
    }

    private static func randomString(_ length: Int) -> String {
        let characters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        return String((0..<length).map { _ in characters.randomElement() ?? "A" })
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? Int { return number }
        if let number = value as? NSNumber { return number.intValue }
        if let text = value as? String { return Int(text) }
        return nil
    }

    private static func stringValue(_ value: Any?) -> String {
        if let text = value as? String { return text }
        if let number = value as? NSNumber { return number.stringValue }
        return ""
    }

    private static func json(_ text: String) throws -> [String: Any] {
        let cleaned = text.replacingOccurrences(of: "&&&START&&&", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = cleaned.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              let dictionary = object as? [String: Any] else {
            throw XiaomiCloudError.badResponse
        }
        return dictionary
    }

    private static func query(_ pairs: [(String, String)]) -> String {
        var allowed = CharacterSet()
        allowed.insert(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return pairs.map { pair in
            let key = pair.0.addingPercentEncoding(withAllowedCharacters: allowed) ?? pair.0
            let value = pair.1.addingPercentEncoding(withAllowedCharacters: allowed) ?? pair.1
            return "\(key)=\(value)"
        }.joined(separator: "&")
    }

    private static func makeNonce(millis: Int) -> String {
        var bytes = [UInt8]((0..<8).map { _ in UInt8.random(in: 0...255) })
        let minutes = UInt32(clamping: millis / 60000)
        bytes.append(UInt8((minutes >> 24) & 0xFF))
        bytes.append(UInt8((minutes >> 16) & 0xFF))
        bytes.append(UInt8((minutes >> 8) & 0xFF))
        bytes.append(UInt8(minutes & 0xFF))
        return Data(bytes).base64EncodedString()
    }

    private static func signedNonce(ssecurity: String, nonce: String) -> String {
        let secret = Data(base64Encoded: ssecurity) ?? Data()
        let rawNonce = Data(base64Encoded: nonce) ?? Data()
        let digest = SHA256.hash(data: secret + rawNonce)
        return Data(digest).base64EncodedString()
    }

    private static func encSignature(url: String, signedNonce: String, params: [(String, String)]) -> String {
        var path = url
        if let range = url.range(of: "com") {
            path = String(url[range.upperBound...]).replacingOccurrences(of: "/app/", with: "/")
        }
        var parts = ["POST", path]
        for (key, value) in params { parts.append("\(key)=\(value)") }
        parts.append(signedNonce)
        let joined = parts.joined(separator: "&")
        let digest = Insecure.SHA1.hash(data: Data(joined.utf8))
        return Data(digest).base64EncodedString()
    }

    private static func rc4Encrypt(password: String, payload: String) -> String {
        let key = [UInt8](Data(base64Encoded: password) ?? Data())
        guard !key.isEmpty else { return payload }
        var cipher = XiaomiRC4(key: key)
        _ = cipher.process([UInt8](repeating: 0, count: 1024))
        let output = cipher.process([UInt8](Data(payload.utf8)))
        return Data(output).base64EncodedString()
    }

    private static func rc4Decrypt(password: String, payload: String) -> Data {
        let key = [UInt8](Data(base64Encoded: password) ?? Data())
        guard !key.isEmpty else { return Data() }
        var cipher = XiaomiRC4(key: key)
        _ = cipher.process([UInt8](repeating: 0, count: 1024))
        let input = [UInt8](Data(base64Encoded: payload.trimmingCharacters(in: .whitespacesAndNewlines)) ?? Data())
        return Data(cipher.process(input))
    }
}

private struct XiaomiRC4 {
    private var state = Array(UInt8.min...UInt8.max)
    private var i = 0
    private var j = 0

    init(key: [UInt8]) {
        var j = 0
        for i in 0..<256 {
            j = (j + Int(state[i]) + Int(key[i % key.count])) & 0xFF
            state.swapAt(i, j)
        }
    }

    mutating func process(_ data: [UInt8]) -> [UInt8] {
        var output = [UInt8](repeating: 0, count: data.count)
        for index in 0..<data.count {
            i = (i + 1) & 0xFF
            j = (j + Int(state[i])) & 0xFF
            state.swapAt(i, j)
            let keyByte = state[(Int(state[i]) + Int(state[j])) & 0xFF]
            output[index] = data[index] ^ keyByte
        }
        return output
    }
}
