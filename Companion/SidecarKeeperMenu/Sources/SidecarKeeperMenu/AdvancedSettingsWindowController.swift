import AppKit
import SwiftUI

@MainActor
final class AdvancedSettingsWindowController: NSWindowController {
    private let model: AdvancedSettingsView.Model
    private let didApply: @MainActor () -> Void

    init(settings: AdvancedSettings, didApply: @escaping @MainActor () -> Void) {
        model = AdvancedSettingsView.Model(settings: settings)
        self.didApply = didApply

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 590, height: 610),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Réglages SidecarKeeper"
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 520, height: 560)
        window.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        window.standardWindowButton(.zoomButton)?.isEnabled = false
        super.init(window: window)

        let hostingView = NSHostingView(rootView: AdvancedSettingsView(
            model: model,
            save: { [weak self] in self?.saveSettings() },
            close: { [weak self] in self?.window?.close() }
        ))
        hostingView.sizingOptions = []
        window.contentView = hostingView
        window.center()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) n’est pas pris en charge")
    }

    func present(_ settings: AdvancedSettings) {
        model.reset(settings)
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }

    private func saveSettings() {
        guard !model.isApplying, model.hasChanges else { return }
        let candidate = model.draft
        if candidate.wired && !model.original.wired {
            let alert = NSAlert()
            alert.messageText = "Activer la connexion USB uniquement ?"
            alert.informativeText = "Ce mode expérimental attend un câble USB et ne reprend pas en Wi‑Fi si l’iPad est débranché."
            alert.addButton(withTitle: "Activer et redémarrer")
            alert.addButton(withTitle: "Annuler")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
        }

        if !candidate.differsInKeeperConfiguration(from: model.original) {
            SidecarDisplayPreferences.save(forceExtendedDisplay: candidate.forceExtendedDisplay)
            model.markSaved(candidate)
            model.status = candidate.forceExtendedDisplay
                ? "Préférence enregistrée. Le mode étendu sera appliqué à la connexion Sidecar détectée."
                : "Préférence enregistrée. La session affichée n’a pas été modifiée."
            didApply()
            return
        }

        model.isApplying = true
        model.status = "Validation et redémarrage du service…"
        Task { [weak self] in
            let result = await Task.detached(priority: .userInitiated) {
                SidecarKeeperConfiguration.apply(candidate)
            }.value
            self?.finishApplying(result, settings: candidate)
        }
    }

    private func finishApplying(_ result: ConfigurationApplyResult, settings: AdvancedSettings) {
        model.isApplying = false
        switch result {
        case .applied:
            SidecarDisplayPreferences.save(forceExtendedDisplay: settings.forceExtendedDisplay)
            model.markSaved(settings)
            model.status = "Réglages appliqués. Le service Homebrew a redémarré."
            didApply()
        case .validationFailed:
            model.status = "SidecarKeeper a refusé la configuration. Le fichier précédent a été restauré."
        case .restartFailed:
            SidecarDisplayPreferences.save(forceExtendedDisplay: settings.forceExtendedDisplay)
            model.markSaved(settings)
            model.status = "Le fichier est enregistré, mais le service n’a pas redémarré. Lance brew services restart sidecarkeeper dans le Terminal."
            didApply()
        case .failed(let message):
            model.status = message
        }
    }
}
