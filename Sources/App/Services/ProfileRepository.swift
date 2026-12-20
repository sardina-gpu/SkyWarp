import Foundation

/// Persists the non-secret profile in `UserDefaults` and the secrets in the Keychain.
struct ProfileRepository {
    private let defaults: UserDefaults
    private let keychain: KeychainStore

    private let profileKey = "skywarp.profile.v1"
    private let secretsAccount = "warp.secrets.v1"

    init(
        defaults: UserDefaults = .standard,
        keychain: KeychainStore = KeychainStore(service: "com.skywarp.app.credentials")
    ) {
        self.defaults = defaults
        self.keychain = keychain
    }

    func loadProfile() -> WarpProfile? {
        guard let data = defaults.data(forKey: profileKey) else { return nil }
        return try? JSONDecoder().decode(WarpProfile.self, from: data)
    }

    func loadSecrets() -> WarpSecrets? {
        guard let data = keychain.data(account: secretsAccount) else { return nil }
        return try? JSONDecoder().decode(WarpSecrets.self, from: data)
    }

    func save(profile: WarpProfile, secrets: WarpSecrets) throws {
        let encoder = JSONEncoder()
        let secretsData = try encoder.encode(secrets)
        try keychain.set(secretsData, account: secretsAccount)
        defaults.set(try encoder.encode(profile), forKey: profileKey)
    }

    func saveProfile(_ profile: WarpProfile) throws {
        defaults.set(try JSONEncoder().encode(profile), forKey: profileKey)
    }

    func clear() {
        defaults.removeObject(forKey: profileKey)
        try? keychain.remove(account: secretsAccount)
    }
}
