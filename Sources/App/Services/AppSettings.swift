import Combine
import Foundation

/// User preferences persisted in `UserDefaults`.
@MainActor
final class AppSettings: ObservableObject {
    @Published var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    @Published var selectedEndpointId: String {
        didSet { defaults.set(selectedEndpointId, forKey: Keys.endpoint) }
    }

    @Published var ipv6Enabled: Bool {
        didSet { defaults.set(ipv6Enabled, forKey: Keys.ipv6) }
    }

    @Published var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let appearance = "skywarp.settings.appearance"
        static let endpoint = "skywarp.settings.endpoint"
        static let ipv6 = "skywarp.settings.ipv6"
        static let onboarding = "skywarp.settings.onboarding"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedAppearance = defaults.string(forKey: Keys.appearance).flatMap(AppAppearance.init(rawValue:)) ?? .system
        appearance = storedAppearance
        let storedEndpoint = defaults.string(forKey: Keys.endpoint) ?? WarpEndpointCatalog.automaticId
        selectedEndpointId = WarpEndpointCatalog.preset(for: storedEndpoint).id
        ipv6Enabled = (defaults.object(forKey: Keys.ipv6) as? Bool) ?? true
        hasCompletedOnboarding = defaults.bool(forKey: Keys.onboarding)
    }
}
