import Foundation
import CryptoKit
import CommonCrypto
import Security

enum CuktechSecrets {
    private static let service = "com.cuktech.powercontrol"
    private static let account = "miot-device-token"

    static func loadToken() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, data.count == 12 else { return nil }
        return data
    }

    static func saveToken(_ token: Data) throws {
        guard token.count == 12 else { throw CuktechCryptoError.invalidToken }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var attributes = query
        attributes[kSecValueData as String] = token
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw CuktechCryptoError.keychain(status) }
    }
}

enum CuktechCryptoError: Error, LocalizedError {
    case invalidToken
    case invalidFrame
    case authenticationFailed
    case cryptoFailure(Int)
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .invalidToken: return "Token MiOT phải gồm đúng 24 ký tự hex (12 byte)."
        case .invalidFrame: return "Khung dữ liệu MiOT không hợp lệ."
        case .authenticationFailed: return "Xác thực mã hóa AES-CCM thất bại."
        case .cryptoFailure(let status): return "Lỗi mã hóa hệ thống: \(status)."
        case .keychain(let status): return "Không lưu được token an toàn: \(status)."
        }
    }
}

struct CuktechSessionKeys {
    let deviceKey: Data
    let appKey: Data
    let deviceIV: Data
    let appIV: Data

    init(token: Data, appRandom: Data, deviceRandom: Data) throws {
        guard token.count == 12, appRandom.count == 16, deviceRandom.count == 16 else {
            throw CuktechCryptoError.invalidToken
        }
        let salt = appRandom + deviceRandom
        let derived = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: token),
            salt: salt,
            info: Data("mible-login-info".utf8),
            outputByteCount: 64
        )
        let bytes = derived.withUnsafeBytes { Array($0) }
        deviceKey = Data(bytes[0..<16])
        appKey = Data(bytes[16..<32])
        deviceIV = Data(bytes[32..<36])
        appIV = Data(bytes[36..<40])
    }

    func verifyDevice(random: Data, appRandom: Data, supplied: Data) -> Bool {
        let expected = HMAC<SHA256>.authenticationCode(
            for: random + appRandom, using: SymmetricKey(data: deviceKey)
        )
        return Data(expected) == supplied
    }

    func appProof(appRandom: Data, deviceRandom: Data) -> Data {
        let proof = HMAC<SHA256>.authenticationCode(
            for: appRandom + deviceRandom, using: SymmetricKey(data: appKey)
        )
        return Data(proof)
    }

    func encrypt(_ plaintext: Data, counter: UInt32) throws -> Data {
        let nonce = appIV + Data(repeating: 0, count: 4) + counter.littleEndianData
        return try AESCCM.encrypt(plaintext, key: appKey, nonce: nonce, tagLength: 4)
    }

    func decrypt(_ ciphertextAndTag: Data, counter: UInt32) throws -> Data {
        let nonce = deviceIV + Data(repeating: 0, count: 4) + counter.littleEndianData
        return try AESCCM.decrypt(ciphertextAndTag, key: deviceKey, nonce: nonce, tagLength: 4)
    }
}

private extension UInt32 {
    var littleEndianData: Data {
        var value = littleEndian
        return Data(bytes: &value, count: MemoryLayout<UInt32>.size)
    }
}

/// AES-CCM matching the charger's MIoT BLE framing: 12-byte nonce (L=3), 4-byte tag.
enum AESCCM {
    static func encrypt(_ plaintext: Data, key: Data, nonce: Data, tagLength: Int) throws -> Data {
        guard nonce.count == 12, (2...16).contains(tagLength), tagLength % 2 == 0,
              plaintext.count < 0x1000000 else { throw CuktechCryptoError.invalidFrame }
        let mac = try authenticationTag(plaintext, key: key, nonce: nonce, tagLength: tagLength)
        let s0 = try aesBlock(counterBlock(nonce: nonce, counter: 0), key: key)
        let encrypted = try cryptCTR(plaintext, key: key, nonce: nonce, startCounter: 1)
        return encrypted + xorPrefix(mac, s0.prefix(tagLength))
    }

    static func decrypt(_ input: Data, key: Data, nonce: Data, tagLength: Int) throws -> Data {
        guard input.count >= tagLength, nonce.count == 12 else { throw CuktechCryptoError.invalidFrame }
        let encrypted = input.dropLast(tagLength)
        let suppliedTag = input.suffix(tagLength)
        let plaintext = try cryptCTR(Data(encrypted), key: key, nonce: nonce, startCounter: 1)
        let expected = try authenticationTag(plaintext, key: key, nonce: nonce, tagLength: tagLength)
        let s0 = try aesBlock(counterBlock(nonce: nonce, counter: 0), key: key)
        let tag = xorPrefix(expected, s0.prefix(tagLength))
        guard constantTimeEqual(Data(tag), Data(suppliedTag)) else {
            throw CuktechCryptoError.authenticationFailed
        }
        return plaintext
    }

    private static func authenticationTag(_ plaintext: Data, key: Data, nonce: Data, tagLength: Int) throws -> Data {
        let flags = UInt8(((tagLength - 2) / 2) << 3) | 0x02
        var b0 = Data([flags]) + nonce
        let length = plaintext.count
        b0.append(contentsOf: [UInt8((length >> 16) & 0xff), UInt8((length >> 8) & 0xff), UInt8(length & 0xff)])
        var mac = Data(repeating: 0, count: 16)
        mac = try aesBlock(xorBlock(b0, mac), key: key)
        if !plaintext.isEmpty {
            let bytes = Array(plaintext)
            for offset in stride(from: 0, to: bytes.count, by: 16) {
                let end = min(offset + 16, bytes.count)
                var block = Data(bytes[offset..<end])
                if block.count < 16 { block.append(Data(repeating: 0, count: 16 - block.count)) }
                mac = try aesBlock(xorBlock(mac, block), key: key)
            }
        }
        return mac.prefix(tagLength)
    }

    private static func cryptCTR(_ input: Data, key: Data, nonce: Data, startCounter: UInt32) throws -> Data {
        let bytes = Array(input)
        var output = Data()
        for offset in stride(from: 0, to: bytes.count, by: 16) {
            let counter = startCounter + UInt32(offset / 16)
            let stream = try aesBlock(counterBlock(nonce: nonce, counter: counter), key: key)
            let end = min(offset + 16, bytes.count)
            for index in offset..<end {
                output.append(bytes[index] ^ stream[index - offset])
            }
        }
        return output
    }

    private static func counterBlock(nonce: Data, counter: UInt32) -> Data {
        Data([0x02]) + nonce + Data([UInt8((counter >> 16) & 0xff),
                                      UInt8((counter >> 8) & 0xff), UInt8(counter & 0xff)])
    }

    private static func aesBlock(_ block: Data, key: Data) throws -> Data {
        guard block.count == 16, key.count == 16 else { throw CuktechCryptoError.invalidFrame }
        var output = Data(count: 16)
        let outputCount = 16
        var moved: size_t = 0
        let status = output.withUnsafeMutableBytes { outBuffer in
            block.withUnsafeBytes { inputBuffer in
                key.withUnsafeBytes { keyBuffer in
                    CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionECBMode), keyBuffer.baseAddress, key.count,
                            nil, inputBuffer.baseAddress, block.count,
                            outBuffer.baseAddress, outputCount, &moved)
                }
            }
        }
        guard status == kCCSuccess, moved == 16 else { throw CuktechCryptoError.cryptoFailure(Int(status)) }
        return output
    }

    private static func xorPrefix(_ lhs: Data, _ rhs: Data.SubSequence) -> Data {
        Data(zip(lhs, rhs).map(^))
    }

    private static func xorBlock(_ lhs: Data, _ rhs: Data) -> Data {
        Data(zip(lhs, rhs).map(^))
    }

    private static func constantTimeEqual(_ lhs: Data, _ rhs: Data) -> Bool {
        guard lhs.count == rhs.count else { return false }
        return zip(lhs, rhs).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }
}
