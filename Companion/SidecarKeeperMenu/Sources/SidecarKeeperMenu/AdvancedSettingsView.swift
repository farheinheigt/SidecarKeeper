import SwiftUI

@MainActor
struct AdvancedSettingsView: View {
    @MainActor
    final class Model: ObservableObject {
        @Published private(set) var original: AdvancedSettings
        @Published var draft: AdvancedSettings
        @Published var status: String?
        @Published var isApplying = false

        init(settings: AdvancedSettings) {
            original = settings
            draft = settings
        }

        var hasChanges: Bool { draft != original }

        var keeperConfigurationChanged: Bool {
            draft.differsInKeeperConfiguration(from: original)
        }

        func reset(_ settings: AdvancedSettings) {
            original = settings
            draft = settings
            status = nil
            isApplying = false
        }

        func markSaved(_ settings: AdvancedSettings) {
            original = settings
            draft = settings
        }
    }

    @ObservedObject var model: Model
    let save: @MainActor () -> Void
    let close: @MainActor () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("iPad") {
                    TextField("Cible", text: $model.draft.device, prompt: Text("Automatique · premier iPad joignable"))
                        .accessibilityLabel("Nom de l’iPad")
                }
                Section {
                    Picker("Mode à utiliser", selection: $model.draft.displayMode) {
                        ForEach(SidecarDisplayMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Mode d’affichage de l’iPad")
                    Text(model.draft.displayMode.explanation)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Affichage Sidecar")
                } footer: {
                    Text("Le compagnon ne touche qu’à un écran externe nommé « Sidecar ». L’écran principal n’est jamais modifié; les changements sont limités à la session macOS courante.")
                }
                Section("Délais (en secondes)") {
                    TextField("Vérification", text: $model.draft.interval, prompt: Text("15"))
                        .accessibilityLabel("Intervalle de vérification en secondes")
                    TextField("Après réveil ou déverrouillage", text: $model.draft.settle, prompt: Text("8"))
                        .accessibilityLabel("Délai après réveil ou déverrouillage en secondes")
                    TextField("Délai maximal du lanceur", text: $model.draft.timeout, prompt: Text("30"))
                        .accessibilityLabel("Délai maximal du lanceur en secondes")
                }
                Section {
                    Toggle("Connexion USB uniquement", isOn: $model.draft.wired)
                    TextField("Nom USB de l’iPad", text: $model.draft.usbMatch, prompt: Text("iPad"))
                } header: {
                    Text("Transport")
                } footer: {
                    if model.draft.wired {
                        Text("Mode expérimental. Sans iPad branché, la reconnexion attend. Aucune bascule vers le Wi‑Fi.")
                    }
                }
                Section {
                    TextField("Lanceur", text: $model.draft.launcher, prompt: Text("Valeur par défaut"))
                        .accessibilityLabel("Chemin du lanceur SidecarLauncher")
                    TextField("Journal", text: $model.draft.log, prompt: Text("~/Library/Logs/sidecar-keeper.log"))
                        .accessibilityLabel("Chemin du journal")
                } header: {
                    Text("Chemins facultatifs")
                } footer: {
                    Text("Les champs laissés vides utilisent les valeurs par défaut de SidecarKeeper.")
                }
            }
            .formStyle(.grouped)
            .frame(maxHeight: .infinity)

            footer
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 16)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.keeperConfigurationChanged
                ? "Les réglages SidecarKeeper sont validés puis son service Homebrew est redémarré."
                : "Cette préférence est propre au compagnon et ne redémarre pas le service Homebrew.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if let status = model.status {
                Text(verbatim: status)
                    .font(.footnote)
                    .lineLimit(3)
            }
            HStack {
                Spacer()
                Button("Fermer", action: close)
                    .keyboardShortcut(.cancelAction)
                Button(model.keeperConfigurationChanged ? "Enregistrer et redémarrer" : "Enregistrer", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.isApplying || !model.hasChanges)
            }
        }
    }
}
