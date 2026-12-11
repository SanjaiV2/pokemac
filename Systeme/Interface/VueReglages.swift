// Le contenu de la fenêtre de réglages (SwiftUI). Tout s'applique tout de suite.

import SwiftUI

struct VueReglages: View {
    @Bindable var modele: ModeleReglages
    @State private var confirmerEffacer = false
    @State private var confirmerReinitialiser = false

    var body: some View {
        Form {
            Section("Général") {
                Toggle("Ouvrir PokéMac au démarrage de la session", isOn: Binding(
                    get: { modele.lancement == .actif || modele.lancement == .aValider },
                    set: { modele.ouvrirAuDemarrage($0) }
                ))
                if let message = modele.lancement.message {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(message, systemImage: "exclamationmark.triangle")
                            .font(.callout)
                            .foregroundStyle(.orange)
                        if modele.lancement == .aValider {
                            Button("Ouvrir Réglages Système…") { modele.ouvrirReglagesSysteme() }
                        }
                    }
                }
                LabeledContent("Volume des sons") {
                    HStack {
                        Slider(value: $modele.preferences.volume, in: 0...1)
                        Text("\(Int((modele.preferences.volume * 100).rounded())) %")
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }
                Picker("Fréquence des réactions", selection: $modele.preferences.frequence) {
                    ForEach(FrequenceReactions.allCases, id: \.self) { Text($0.titre).tag($0) }
                }
                Picker("Heure de coucher", selection: $modele.preferences.heureCoucher) {
                    ForEach(ReglagesPreferences.heuresCoucher, id: \.self) { heure in
                        Text(heure == 0 ? "Minuit" : "\(heure) h").tag(heure)
                    }
                }
            }

            Section {
                ForEach(FamilleReactions.allCases, id: \.self) { famille in
                    Toggle(isOn: Binding(
                        get: { modele.estActive(famille) },
                        set: { modele.activer(famille, $0) }
                    )) {
                        Text(famille.titre)
                        Text(famille.detail)
                    }
                }
            } header: {
                Text("Réactions")
            } footer: {
                Text("Une famille coupée ne déclenche plus rien, tout de suite. Le sommeil, les caresses et la disparition en plein écran continuent.")
            }

            Section("Profil") {
                Button("Effacer le profil…", role: .destructive) { confirmerEffacer = true }
                Button("Réinitialiser les réglages…") { confirmerReinitialiser = true }
            }

            Section("Vie privée") {
                Text("Tout reste sur ton Mac. PokéMac n'enregistre aucun nom d'app : seulement des catégories (code, vidéo, musique…) et des durées. Aucune permission d'enregistrement de l'écran ni d'accessibilité n'est demandée.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Effacer le profil ?", isPresented: $confirmerEffacer) {
            Button("Effacer le profil", role: .destructive) { modele.effacerProfil() }
        } message: {
            Text("Son nom, ses curseurs, ses objets et ses souvenirs seront perdus. L'écran d'accueil s'ouvrira au prochain lancement.")
        }
        .confirmationDialog("Réinitialiser les réglages ?", isPresented: $confirmerReinitialiser) {
            Button("Réinitialiser") { modele.reinitialiser() }
        } message: {
            Text("Toutes les réactions sont rétablies, le volume revient à 40 %, la fréquence à « Normale » et le coucher à 23 h.")
        }
    }
}
