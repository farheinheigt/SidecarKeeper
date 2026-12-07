import Foundation

enum SidecarDisplayMode: String, CaseIterable, Identifiable, Sendable {
    case system
    case extended
    case mirrored

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "Par défaut"
        case .extended: "Étendu"
        case .mirrored: "Recopie"
        }
    }

    var explanation: String {
        switch self {
        case .system:
            "Laisse macOS choisir. Ce choix n’annule pas une disposition déjà appliquée pendant la session."
        case .extended:
            "Utilise l’iPad comme écran supplémentaire à chaque connexion Sidecar détectée."
        case .mirrored:
            "Recopie l’écran principal du Mac sur l’iPad à chaque connexion Sidecar détectée."
        }
    }
}

enum SidecarDisplayPreferences {
    private static let displayModeKey = "sidecarDisplayMode"
    private static let legacyForceExtendedDisplayKey = "forceExtendedSidecarDisplay"

    static var displayMode: SidecarDisplayMode {
        let defaults = UserDefaults.standard
        if let storedValue = defaults.string(forKey: displayModeKey),
           let mode = SidecarDisplayMode(rawValue: storedValue) {
            return mode
        }
        return defaults.bool(forKey: legacyForceExtendedDisplayKey) ? .extended : .system
    }

    static func save(displayMode: SidecarDisplayMode) {
        let defaults = UserDefaults.standard
        defaults.set(displayMode.rawValue, forKey: displayModeKey)
        defaults.removeObject(forKey: legacyForceExtendedDisplayKey)
    }
}
