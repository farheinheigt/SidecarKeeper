import Foundation

enum SidecarDisplayPreferences {
    private static let forceExtendedDisplayKey = "forceExtendedSidecarDisplay"

    static var forceExtendedDisplay: Bool {
        UserDefaults.standard.bool(forKey: forceExtendedDisplayKey)
    }

    static func save(forceExtendedDisplay: Bool) {
        UserDefaults.standard.set(forceExtendedDisplay, forKey: forceExtendedDisplayKey)
    }
}
