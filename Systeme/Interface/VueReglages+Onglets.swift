// Les onglets de la V2 dans les réglages : le compte et les amis, la santé et la météo, les bonus.
// Tout ce qui demande une permission ou Internet est éteint tant qu'on ne l'allume pas ici.

import SwiftUI

extension VueReglages {
    // MARK: - Amis

    @ViewBuilder var amis: some View {
        if let modeleFiche, let social = modeleFiche.social {
            ReglagesAmis(modele: modele, modeleFiche: modeleFiche, social: social, accent: accent)
        }
    }

    // MARK: - Santé et météo

    var sante: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                TitreSection("Elle prend soin de toi")
                PanneauNuit {
                    ForEach(Array(RappelSante.allCases.enumerated()), id: \.element) { rang, rappel in
                        if rang > 0 { FiletNuit() }
                        let (emoji, titre, detail) = Self.textes(rappel)
                        LigneOption(emoji: emoji, titre: titre, detail: detail, accent: accent, actif: Binding(
                            get: { modele.preferences.rappels.contains(rappel) },
                            set: { if $0 { modele.preferences.rappels.insert(rappel) } else { modele.preferences.rappels.remove(rappel) } }
                        ))
                    }
                }
                Text("Elle le fait avec toi, une seule fois, et jamais en réunion ni en plein écran.")
                    .font(StyleNuit.police(11)).foregroundStyle(StyleNuit.doux)
            }
            VStack(alignment: .leading, spacing: 8) {
                TitreSection("Météo")
                ReglageVille(ville: $modele.preferences.ville, accent: accent)
            }
        }
    }

    private static func textes(_ r: RappelSante) -> (String, String, String) {
        switch r {
        case .pause: ("🙆", "La pause", "Après 1 h 30 devant l'écran, elle s'étire.")
        case .eau: ("💧", "Le verre d'eau", "Toutes les 2 heures, elle boit un verre avec toi.")
        case .yeux: ("👀", "Les yeux", "Toutes les 20 minutes, elle regarde au loin 20 secondes.")
        }
    }

    // MARK: - Bonus

    var bonus: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                TitreSection("Écrire un mot depuis n'importe où")
                PanneauNuit {
                    ligne {
                        Text("Raccourci clavier").font(StyleNuit.police(13, .semibold))
                        SelecteurNuit(choix: $modele.preferences.raccourci,
                                      options: RaccourciMot.allCases.map { ($0, $0.titre) }, accent: accent)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                TitreSection("Réactions en plus")
                PanneauNuit {
                    LigneOption(emoji: "📦", titre: "Tes téléchargements",
                                detail: "Elle attrape le colis quand un fichier est arrivé. Elle ne lit jamais ce qu'il y a dedans.",
                                accent: accent, actif: $modele.preferences.telechargements)
                    FiletNuit()
                    LigneOption(emoji: "⌨️", titre: "Ton rythme de frappe",
                                detail: "Elle s'emballe quand tu tapes vite. Elle compte les touches, sans jamais savoir lesquelles.",
                                accent: accent, actif: Binding(get: { modele.preferences.clavier }, set: { actif in
                                    if actif, !CapteurClavier.autorise { CapteurClavier.demander() }
                                    modele.preferences.clavier = actif
                                }))
                    if modele.preferences.clavier, !CapteurClavier.autorise {
                        Text("Autorise PokéMac dans Réglages Système › Confidentialité et sécurité › Surveillance de l'entrée, puis relance l'app.")
                            .font(StyleNuit.police(11))
                            .foregroundStyle(StyleNuit.alerte)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding([.horizontal, .bottom], 14)
                    }
                }
            }
        }
    }
}

/// Une option à allumer : un emoji, un titre, ce qu'elle fait.
struct LigneOption: View {
    let emoji: String
    let titre: String
    let detail: String
    let accent: Color
    @Binding var actif: Bool

    var body: some View {
        Toggle(isOn: $actif) {
            HStack(spacing: 11) {
                Text(emoji)
                    .font(.system(size: 17))
                    .frame(width: 34, height: 34)
                    .background(actif ? accent.opacity(0.3) : StyleNuit.fond.opacity(0.9), in: RoundedRectangle(cornerRadius: StyleNuit.rayonControle))
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(StyleNuit.police(13, .semibold))
                    Text(detail).font(StyleNuit.police(11)).foregroundStyle(StyleNuit.doux).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .toggleStyle(InterrupteurNuit(accent: accent))
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}

/// La ville de la météo, cherchée une fois par son nom.
private struct ReglageVille: View {
    @Binding var ville: VilleMeteo?
    let accent: Color
    @State private var nom = ""
    @State private var cherche = false
    @State private var erreur: String?

    var body: some View {
        PanneauNuit {
            VStack(alignment: .leading, spacing: 10) {
                if let ville {
                    HStack(spacing: 10) {
                        Text("☂️").font(.system(size: 20))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ville.nom).font(StyleNuit.police(14, .bold))
                            Text("Parapluie s'il pleut, écharpe et flocons s'il neige.")
                                .font(StyleNuit.police(11)).foregroundStyle(StyleNuit.doux)
                        }
                        Spacer()
                        Button("Éteindre") { self.ville = nil }.buttonStyle(BoutonNuit())
                    }
                } else {
                    Text("Le temps qu'il fait chez toi").font(StyleNuit.police(13, .semibold))
                    HStack(spacing: 8) {
                        ChampNuit("Ta ville", texte: $nom, max: 60, valider: chercher)
                        Button(cherche ? "Je cherche…" : "Choisir", action: chercher)
                            .buttonStyle(BoutonNuit(ton: .accent(accent)))
                            .disabled(cherche || vide)
                    }
                }
                Text(erreur ?? "Le nom de ta ville part chez Open-Meteo, un service gratuit et sans compte. Tes amis ne le voient pas.")
                    .font(StyleNuit.police(11))
                    .foregroundStyle(erreur == nil ? StyleNuit.doux : StyleNuit.alerte)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
        }
    }

    private var vide: Bool { nom.trimmingCharacters(in: .whitespaces).isEmpty }

    private func chercher() {
        guard !vide, !cherche else { return }
        cherche = true
        erreur = nil
        Task {
            do {
                ville = try await ServiceMeteo.chercher(nom.trimmingCharacters(in: .whitespaces))
                if ville == nil { erreur = "Je ne trouve pas cette ville. Vérifie son nom." }
            } catch {
                erreur = "Pas de réponse de la météo. Vérifie ta connexion et réessaie."
            }
            cherche = false
        }
    }
}

// MARK: - Le compte

private struct ReglagesAmis: View {
    @Bindable var modele: ModeleReglages
    let modeleFiche: ModeleFiche
    let social: ServiceSocial
    let accent: Color

    @State private var pseudo = ""
    @State private var statut = ""
    @State private var codeSecours: String?
    @State private var erreur: String?
    @State private var info: String?
    @State private var confirmerSuppression = false

    private static let idees = ["en cours 📚", "en pause ☕️", "dispo pour jouer 🎮", "au dodo 😴"]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let compte = social.compte {
                HStack(alignment: .top, spacing: 22) {
                    identite(compte).frame(maxWidth: .infinity)
                    confidentialite(compte).frame(maxWidth: .infinity)
                }
                if let message = erreur ?? info {
                    Text(message).font(StyleNuit.police(12, .medium)).foregroundStyle(erreur == nil ? accent : StyleNuit.alerte)
                }
                Text("Tes mots passent par le serveur de PokéMac, à Paris, et en sont effacés 10 minutes après la lecture. Ceux que tu gardes restent sur ton Mac.")
                    .font(StyleNuit.police(11))
                    .foregroundStyle(StyleNuit.doux)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                PanneauNuit {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(social.serveurPret ? "Tu n'as pas encore de compte" : "Les amis arrivent bientôt").font(StyleNuit.police(15, .bold))
                        Text(social.serveurPret
                             ? "Choisis un pseudo dans la fiche de ta créature, onglet « Amis ». Ni email ni mot de passe."
                             : "Le serveur de PokéMac n'est pas encore ouvert. Tout le reste marche sans lui.")
                            .font(StyleNuit.police(13))
                            .foregroundStyle(StyleNuit.doux)
                        if social.serveurPret {
                            Button("Choisir un pseudo") { modeleFiche.actions.ouvrirAmis() }
                                .buttonStyle(BoutonNuit(ton: .accent(accent)))
                                .padding(.top, 4)
                        }
                    }
                    .padding(18)
                }
            }
        }
        .onAppear { relire() }
        .onChange(of: social.compte?.id) { relire() }
        .confirmationDialog("Supprimer ton compte ?", isPresented: $confirmerSuppression) {
            Button("Supprimer le compte", role: .destructive) {
                tenter { try await social.supprimerCompte(); return nil }
            }
        } message: {
            Text("Tes amis et tes mots seront effacés du serveur tout de suite. Ta créature reste ici, sur ton Mac.")
        }
    }

    private func relire() {
        pseudo = social.compte?.pseudo ?? ""
        statut = social.compte?.statut ?? ""
    }

    private func identite(_ compte: MonCompte) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TitreSection("Ce que voient tes amis")
            PanneauNuit {
                bloc {
                    Text("Ton pseudo").font(StyleNuit.police(13, .semibold))
                    champ("Pseudo", $pseudo, max: ReglagesPartages.longueurMaxPseudo, change: pseudo != compte.pseudo && !pseudo.isEmpty) { $0.pseudo = pseudo }
                }
                FiletNuit()
                bloc {
                    Text("Son petit panneau").font(StyleNuit.police(13, .semibold))
                    champ("Rien d'écrit", $statut, max: ReglagesPartages.longueurMaxStatut, change: statut != compte.statut ?? "") {
                        $0.statut = statut.isEmpty ? nil : statut
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible())], spacing: 6) {
                        ForEach(Self.idees, id: \.self) { idee in
                            Button(idee) {
                                statut = idee
                                enregistrer { $0.statut = idee }
                            }
                            .buttonStyle(.plain)
                            .font(StyleNuit.police(11.5, .medium))
                            .lineLimit(1)
                            .foregroundStyle(StyleNuit.doux)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(StyleNuit.fond.opacity(0.8), in: Capsule())
                        }
                    }
                }
            }
        }
    }

    private func confidentialite(_ compte: MonCompte) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TitreSection("Ton compte")
            PanneauNuit {
                LigneOption(emoji: "👻", titre: "Mode fantôme", detail: "Tu parais toujours hors ligne. Les mots arrivent quand même.",
                            accent: accent, actif: Binding(get: { compte.fantome }, set: { f in enregistrer { $0.fantome = f } }))
                FiletNuit()
                LigneOption(emoji: "🔔", titre: "Notifications du Mac", detail: "Un mot arrive pendant qu'elle est cachée : macOS te prévient.",
                            accent: accent, actif: Binding(get: { modele.preferences.notifications }, set: activerNotifications))
                FiletNuit()
                bloc {
                    Text("Changer de Mac").font(StyleNuit.police(13, .semibold))
                    if let codeSecours {
                        Text(codeSecours).font(.system(size: 15, weight: .bold, design: .monospaced)).textSelection(.enabled)
                        Text("Note-le : il ne sera plus montré, et ne sert qu'une fois.")
                            .font(StyleNuit.police(11)).foregroundStyle(StyleNuit.alerte)
                        Button("Copier") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(codeSecours, forType: .string)
                            (info, erreur) = ("Code de secours copié. Colle-le dans un endroit sûr.", nil)
                        }
                        .buttonStyle(BoutonNuit())
                    } else {
                        Text(compte.secours ? "Tu as déjà un code de secours. En créer un autre annule l'ancien."
                             : "Un code de secours retrouve ta créature et tes amis sur un autre Mac.")
                            .font(StyleNuit.police(11)).foregroundStyle(StyleNuit.doux).fixedSize(horizontal: false, vertical: true)
                        Button("Créer un code de secours") { tenter { codeSecours = try await social.codeDeSecours(); return nil } }
                            .buttonStyle(BoutonNuit())
                    }
                }
                FiletNuit()
                bloc {
                    Button("Supprimer mon compte…") { confirmerSuppression = true }.buttonStyle(BoutonNuit(ton: .danger))
                }
            }
        }
    }

    private func bloc<Contenu: View>(@ViewBuilder _ contenu: () -> Contenu) -> some View {
        VStack(alignment: .leading, spacing: 8, content: contenu)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func champ(_ titre: String, _ texte: Binding<String>, max: Int, change: Bool,
                       _ modifier: @escaping (inout MonCompte) -> Void) -> some View {
        HStack(spacing: 6) {
            ChampNuit(titre, texte: texte, max: max) { if change { enregistrer(modifier) } }
            if change {
                Button("Enregistrer") { enregistrer(modifier) }.buttonStyle(BoutonNuit(ton: .accent(accent)))
            }
        }
    }

    private func enregistrer(_ modifier: @escaping (inout MonCompte) -> Void) {
        tenter { try await social.changer(modifier); return "C'est enregistré." }
    }

    private func activerNotifications(_ actif: Bool) {
        guard actif else { modele.preferences.notifications = false; return }
        Task {
            modele.preferences.notifications = await NotificationsMac.demander()
            if !modele.preferences.notifications { erreur = "macOS bloque les notifications de PokéMac : autorise-les dans Réglages Système › Notifications." }
        }
    }

    private func tenter(_ action: @escaping @MainActor () async throws -> String?) {
        (erreur, info) = (nil, nil)
        Task {
            do { info = try await action() } catch { erreur = (error as? ErreurReseau ?? .inattendue).phrase }
        }
    }
}
