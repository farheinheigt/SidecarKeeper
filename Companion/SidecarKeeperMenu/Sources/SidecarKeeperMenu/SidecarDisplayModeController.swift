import AppKit
import CoreGraphics
import OSLog

@MainActor
final class SidecarDisplayModeController {
    private let logger = Logger(subsystem: "fr.farheinheigt.sidecarkeeper-menu", category: "display-mode")
    private var lastIssue: String?

    func apply(mode: SidecarDisplayMode, for device: String) {
        guard mode != .system else {
            reset()
            return
        }
        guard let issue = Self.apply(mode: mode) else {
            lastIssue = nil
            return
        }
        guard issue != lastIssue else { return }

        lastIssue = issue
        logger.error("Impossible d’appliquer le mode Sidecar \(mode.rawValue, privacy: .public) pour \(device, privacy: .private) : \(issue, privacy: .public)")
    }

    func reset() {
        lastIssue = nil
    }

    private static func apply(mode: SidecarDisplayMode) -> String? {
        guard let onlineDisplays = onlineDisplayIDs() else {
            return "Impossible de lire la liste des écrans macOS."
        }

        let candidates = namedSidecarDisplayIDs()
            .filter { onlineDisplays.contains($0) && CGDisplayIsBuiltin($0) == 0 }

        guard let display = candidates.first else {
            return "Aucun écran Sidecar détecté."
        }
        guard candidates.count == 1 else {
            return "Plusieurs écrans Sidecar sont connectés; aucune modification n’a été faite."
        }
        guard CGDisplayIsMain(display) == 0 else {
            return "L’écran Sidecar est l’écran principal; aucune modification n’a été faite."
        }

        let mainDisplay = CGMainDisplayID()
        guard mainDisplay != kCGNullDirectDisplay, onlineDisplays.contains(mainDisplay) else {
            return "Impossible d’identifier l’écran principal du Mac."
        }

        let isMirrored = CGDisplayIsInMirrorSet(display) != 0
        let mirrorMaster: CGDirectDisplayID
        switch mode {
        case .system:
            return nil
        case .extended:
            guard isMirrored else { return nil }
            guard CGDisplayIsAlwaysInMirrorSet(display) == 0 else {
                return "macOS ne permet pas de retirer cet écran Sidecar du groupe de recopie."
            }
            mirrorMaster = kCGNullDirectDisplay
        case .mirrored:
            if isMirrored, CGDisplayMirrorsDisplay(display) == mainDisplay {
                return nil
            }
            guard CGDisplayIsAlwaysInMirrorSet(display) == 0 else {
                return "macOS ne permet pas de changer le groupe de recopie de cet écran Sidecar."
            }
            mirrorMaster = mainDisplay
        }

        var configuration: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&configuration) == .success, let configuration else {
            return "Impossible de commencer la configuration de l’écran."
        }

        guard CGDisplayIsMain(display) == 0 else {
            CGCancelDisplayConfiguration(configuration)
            return "L’écran Sidecar est devenu l’écran principal; aucune modification n’a été faite."
        }
        guard mode != .mirrored || CGMainDisplayID() == mirrorMaster else {
            CGCancelDisplayConfiguration(configuration)
            return "L’écran principal du Mac a changé; aucune modification n’a été faite."
        }

        let configureResult = CGConfigureDisplayMirrorOfDisplay(
            configuration,
            display,
            mirrorMaster
        )
        guard configureResult == .success else {
            CGCancelDisplayConfiguration(configuration)
            return "macOS a refusé la configuration de l’écran (\(configureResult.rawValue))."
        }

        guard CGDisplayIsMain(display) == 0,
              mode != .mirrored || CGMainDisplayID() == mirrorMaster else {
            CGCancelDisplayConfiguration(configuration)
            return "La disposition des écrans a changé pendant l’opération; aucune modification n’a été faite."
        }

        let completeResult = CGCompleteDisplayConfiguration(configuration, .forSession)
        guard completeResult == .success else {
            CGCancelDisplayConfiguration(configuration)
            return "macOS n’a pas appliqué le mode Sidecar (\(completeResult.rawValue))."
        }
        return nil
    }

    private static func onlineDisplayIDs() -> [CGDirectDisplayID]? {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success else { return nil }
        guard count > 0 else { return [] }

        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &displays, &count) == .success else { return nil }
        return Array(displays.prefix(Int(count)))
    }

    private static func namedSidecarDisplayIDs() -> [CGDirectDisplayID] {
        NSScreen.screens.compactMap { screen in
            guard screen.localizedName.localizedCaseInsensitiveContains("Sidecar"),
                  let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else { return nil }
            return CGDirectDisplayID(number.uint32Value)
        }
    }
}
