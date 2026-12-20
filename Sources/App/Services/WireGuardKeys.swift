import CryptoKit
import Foundation
import Security

enum WireGuardKeysError: LocalizedError {
    case randomGenerationFailed(OSStatus)
    case invalidKeyMaterial

    var errorDescription: String? {
        switch self {
        case .randomGenerationFailed:
            return L10n.t("error.keyGeneration")
        case .invalidKeyMaterial:
            return L10n.t("error.keyGeneration")
        }
    }
}

/// Curve25519 key generation for WireGuard, implemented with CryptoKit so the main
/// app does not have to link the Go bridge that only the extension needs.
enum WireGuardKeys {
    struct KeyPair {
        let privateKeyBase64: String
        let publicKeyBase64: String
    }

    static func generateKeyPair() throws -> KeyPair {
        var bytes = [UInt8](repeating: 0, count: 32)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        guard status == errSecSuccess else {
            throw WireGuardKeysError.randomGenerationFailed(status)
        }

        // Standard Curve25519 clamping, as required for WireGuard private keys.
        bytes[0] &= 248
        bytes[31] &= 127
        bytes[31] |= 64

        let privateKeyData = Data(bytes)
        let privateKey: Curve25519.KeyAgreement.PrivateKey
        do {
            privateKey = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: privateKeyData)
        } catch {
            throw WireGuardKeysError.invalidKeyMaterial
        }
        let publicKeyData = privateKey.publicKey.rawRepresentation
        return KeyPair(
            privateKeyBase64: privateKeyData.base64EncodedString(),
            publicKeyBase64: publicKeyData.base64EncodedString()
        )
    }
}
