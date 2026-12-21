// L'onglet « Amis » de la fiche. Sans compte : à quoi ça sert, ce que voient les amis, et un pseudo à
// choisir. Avec un compte : son code à donner, le code d'un ami à entrer, les demandes et la liste.

import SwiftUI

struct VueAmis: View {
    let modele: ModeleFiche
    let social: ServiceSocial
    let accent: Color
    let nom: String

    @State private var pseudo = ""
    @State private var codeAmi = ""
    @State private var codeSecours = ""
    @State private var montreSecours = false
    @State private var enCours = false
    @State private var aRetirer: Ami?
    @State private var confirmeRemplacement = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !social.serveurPret {
                pasEncore
            } else if let compte = social.compte {
                if social.enPanne { panne }
                if modele.invitation != nil { invitation }
                if !social.demandes.isEmpty { demandes }
                liste
                ajouter(compte)
            } else if social.retrouve {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small)
                    Text(social.enPanne ? "Pas de connexion. Je retrouverai tes amis dès qu'elle revient." : "Je retrouve tes amis…")
                        .font(StyleNuit.police(13)).foregroundStyle(StyleNuit.doux)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                if social.aDemenage { demenagement }
                bienvenue
                retrouver
            }
        }
        .confirmationDialog("Retirer \(aRetirer?.pseudo ?? "") de tes amis ?", isPresented: Binding(
            get: { aRetirer != nil }, set: { if !$0 { aRetirer = nil } }
        ), presenting: aRetirer) { ami in
            Button("Retirer", role: .destructive) { tenter { try await social.retirer(ami.id, bloquer: false); return nil } }
            Button("Retirer et bloquer", role: .destructive) {
                tenter { try await social.retirer(ami.id, bloquer: true); return "\(ami.pseudo) ne pourra plus te trouver. Pour changer d'avis, ajoute son code." }
            }
        } message: { ami in
            Text("Vos créatures ne se rendront plus visite. \(ami.pseudo) ne sera pas prévenu.")
        }
    }

    // MARK: - Avant le compte

    private var pasEncore: some View {
        PanneauNuit {
            VStack(spacing: 10) {
                Text("💌").font(.system(size: 34))
                Text("Les amis arrivent bientôt").font(StyleNuit.police(17, .bold))
                Text("\(nom) pourra porter tes mots à leurs créatures dès que le serveur de PokéMac sera ouvert.")
                    .font(StyleNuit.police(13))
                    .foregroundStyle(StyleNuit.doux)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(26)
            .frame(maxWidth: .infinity)
        }
    }

    /// Une ligne d'information en haut de l'onglet.
    private func ligneInfo(_ icone: String, _ texte: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Image(systemName: icone).foregroundStyle(StyleNuit.alerte)
            Text(texte).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .font(StyleNuit.police(12, .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(StyleNuit.alerte.opacity(0.1), in: RoundedRectangle(cornerRadius: StyleNuit.rayonControle))
        .accessibilityElement(children: .combine)
    }

    private var panne: some View {
        ligneInfo("wifi.slash", "Pas de connexion. Tu peux quand même écrire : \(nom) partira dès qu'elle revient.")
    }

    private var demenagement: some View {
        ligneInfo("shippingbox.fill", "Ta créature a déménagé sur un autre Mac. Pour la ramener ici, utilise un code de secours.")
    }

    private var bienvenue: some View {
        PanneauNuit {
            VStack(alignment: .leading, spacing: 14) {
                Text(modele.invitation == nil ? "\(nom) rend visite aux créatures de tes amis" : "Un ami t'invite ! Choisis un pseudo pour lui répondre")
                    .font(StyleNuit.police(16, .bold))
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 8) {
                    atout("💌", "Tu écris un mot, \(nom) part le porter sur leur écran.")
                    atout("👋", "Toc toc : elle passe la tête chez eux pour dire coucou.")
                    atout("🔒", "Ni email ni mot de passe. Ils voient ton pseudo, \(nom), et si tu es là. Jamais ce que tu fais.")
                }
                FiletNuit()
                HStack(spacing: 8) {
                    ChampNuit("Ton pseudo", texte: $pseudo, max: ReglagesPartages.longueurMaxPseudo, valider: creer)
                    Button("Commencer", action: creer)
                        .buttonStyle(BoutonNuit(ton: .accent(accent)))
                        .disabled(net(pseudo).isEmpty || enCours)
                }
            }
            .padding(18)
        }
    }

    private func atout(_ emoji: String, _ texte: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(emoji).frame(width: 22)
            Text(texte).font(StyleNuit.police(13)).foregroundStyle(StyleNuit.doux).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var retrouver: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(montreSecours ? "Annuler" : "J'ai déjà un compte sur un autre Mac") { montreSecours.toggle() }
                .buttonStyle(.plain)
                .font(StyleNuit.police(12.5, .semibold))
                .foregroundStyle(accent)
            if montreSecours {
                HStack(spacing: 8) {
                    ChampNuit("Ton code de secours", texte: $codeSecours, max: 40) { confirmeRemplacement = !net(codeSecours).isEmpty }
                    Button("Retrouver") { confirmeRemplacement = true }
                        .buttonStyle(BoutonNuit())
                        .disabled(net(codeSecours).isEmpty || enCours)
                }
            }
        }
        .confirmationDialog("Remplacer \(nom) ?", isPresented: $confirmeRemplacement) {
            Button("Retrouver ma créature") {
                tenter {
                    let profil = try await social.recuperer(code: net(codeSecours))
                    modele.actions.remplacer(profil)
                    return "\(profil.nom) est de retour. Crée un nouveau code de secours dans les réglages."
                }
            }
        } message: {
            Text("La créature de ton ancien Mac prendra la place de \(nom). Le code ne marche qu'une fois.")
        }
    }

    private func creer() {
        guard !net(pseudo).isEmpty, !enCours else { return }
        tenter {
            try await social.creerCompte(pseudo: net(pseudo))
            return modele.invitation == nil ? "C'est prêt ! Donne ton code à un ami." : nil
        }
    }

    // MARK: - Avec un compte

    private var invitation: some View {
        PanneauNuit {
            HStack(spacing: 10) {
                Text("💌").font(.system(size: 22))
                Text("Tu as reçu une invitation").font(StyleNuit.police(13.5, .semibold))
                Spacer(minLength: 8)
                Button("Ignorer") { modele.invitation = nil }.buttonStyle(BoutonNuit())
                Button("Devenir amis") {
                    guard let jeton = modele.invitation else { return }
                    tenter {
                        let ami = try await social.accepterInvitation(jeton)
                        modele.invitation = nil
                        return "\(ami) et toi, vous êtes amis !"
                    }
                }
                .buttonStyle(BoutonNuit(ton: .accent(accent)))
            }
            .padding(14)
        }
    }

    private var demandes: some View {
        VStack(alignment: .leading, spacing: 8) {
            TitreSection("Demandes")
            PanneauNuit {
                ForEach(Array(social.demandes.enumerated()), id: \.element.id) { rang, demande in
                    if rang > 0 { FiletNuit() }
                    HStack(spacing: 10) {
                        PortraitAmi(creature: demande.creature.creature)
                        Text(demande.pseudo).font(StyleNuit.police(13.5, .semibold)).lineLimit(1)
                        Spacer(minLength: 8)
                        Button("Refuser") { tenter { try await social.repondreDemande(demande.id, accepter: false); return nil } }
                            .buttonStyle(BoutonNuit())
                        Button("Accepter") {
                            tenter { try await social.repondreDemande(demande.id, accepter: true); return "\(demande.pseudo) et toi, vous êtes amis !" }
                        }
                        .buttonStyle(BoutonNuit(ton: .accent(accent)))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                }
            }
        }
    }

    @ViewBuilder private var liste: some View {
        if social.amis.isEmpty {
            Text("Pas encore d'ami ici. Envoie ton code à quelqu'un : dès que vous êtes reliés, \(nom) peut aller le voir.")
                .font(StyleNuit.police(13))
                .foregroundStyle(StyleNuit.doux)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            PanneauNuit {
                ForEach(Array(tries.enumerated()), id: \.element.id) { rang, ami in
                    if rang > 0 { FiletNuit() }
                    ligne(ami)
                }
            }
        }
    }

    /// Ceux qui sont là d'abord, puis par ordre alphabétique.
    private var tries: [Ami] {
        social.amis.sorted { ($0.estLa ? 0 : 1, $0.pseudo.lowercased()) < ($1.estLa ? 0 : 1, $1.pseudo.lowercased()) }
    }

    private func ligne(_ ami: Ami) -> some View {
        HStack(spacing: 12) {
            PortraitAmi(creature: ami.creature)
                .opacity(ami.presence == .horsLigne ? 0.55 : 1)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(ami.pseudo).font(StyleNuit.police(14, .bold)).lineLimit(1)
                    PastillePresence(presence: ami.presence)
                }
                Text(Self.detail(ami))
                    .font(StyleNuit.police(11.5))
                    .foregroundStyle(StyleNuit.doux)
                    .lineLimit(1)
                niveau(social.liens[ami.id] ?? LienAmi())
            }
            Spacer(minLength: 8)
            if ami.estLa, !social.enPanne {
                Button("Toc toc") {
                    tenter { try await social.tocToc(ami.id); return "\(nom) passe la tête chez \(ami.pseudo)." }
                }
                .buttonStyle(BoutonNuit())
                .disabled(enCours)
                .help("\(nom) va lui faire coucou")
            }
            if ami.presence == .enLigne, !social.enPanne {
                Button("Aller voir") { modele.actions.allerVoir(ami.id) }
                    .buttonStyle(BoutonNuit())
                    .help("\(nom) va chez \(ami.pseudo) : il doit accepter qu'elle entre")
            }
            Button("Écrire") { modele.actions.ecrire(ami.id) }
                .buttonStyle(BoutonNuit(ton: .accent(accent)))
            Menu {
                Button("Retirer ou bloquer…") { aRetirer = ami }
            } label: {
                Image(systemName: "ellipsis").font(.system(size: 12, weight: .bold)).frame(width: 14, height: 14)
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(.plain)
            .foregroundStyle(StyleNuit.doux)
            .fixedSize()
            .accessibilityLabel("Plus, pour \(ami.pseudo)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    /// Le niveau d'amitié : un petit texte et une barre fine.
    private func niveau(_ lien: LienAmi) -> some View {
        HStack(spacing: 6) {
            Text("Niveau \(lien.niveau + 1) · \(lien.nom)")
                .font(StyleNuit.police(10.5, .semibold))
                .foregroundStyle(accent)
            ZStack(alignment: .leading) {
                Capsule().fill(StyleNuit.filet)
                Capsule().fill(accent).frame(width: 46 * lien.progression)
            }
            .frame(width: 46, height: 3)
        }
        .accessibilityElement(children: .combine)
    }

    /// Son petit panneau s'il est là ; sinon, depuis quand il est parti.
    static func detail(_ ami: Ami, maintenant: Date = Date()) -> String {
        if let statut = ami.statut, ami.presence != .horsLigne { return "« \(statut) »" }
        guard ami.presence == .horsLigne, let vuLe = ami.vuLe else { return "\(ami.creature.nom), \(ami.presence.nom.lowercased())" }
        if maintenant.timeIntervalSince(vuLe) < 60 { return "\(ami.creature.nom) vient de partir" }
        let depuis = vuLe.formatted(.relative(presentation: .named, unitsStyle: .wide).locale(Locale(identifier: "fr_FR")))
        return "\(ami.creature.nom), en ligne \(depuis)"
    }

    private func ajouter(_ compte: MonCompte) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TitreSection("Ajouter un ami")
            PanneauNuit {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ton code").font(StyleNuit.police(11.5)).foregroundStyle(StyleNuit.doux)
                        Text(compte.code)
                            .font(.system(size: 21, weight: .bold, design: .monospaced))
                            .textSelection(.enabled)
                            .accessibilityLabel("Ton code ami : \(compte.code)")
                    }
                    Spacer(minLength: 8)
                    Button("Copier") { copier(compte.code); modele.dire("Code copié.") }.buttonStyle(BoutonNuit())
                    Button("Copier une invitation") {
                        tenter {
                            let lien = try await social.lienInvitation()
                            copier(Invitation.message(code: compte.code, lien: lien))
                            return "Invitation copiée : colle-la dans un message."
                        }
                    }
                    .buttonStyle(BoutonNuit())
                    .disabled(enCours)
                }
                .padding(14)
                FiletNuit()
                HStack(spacing: 8) {
                    ChampNuit("Colle ici le code ou l'invitation d'un ami", texte: $codeAmi, max: 400, valider: demander)
                    Button("Ajouter", action: demander)
                        .buttonStyle(BoutonNuit(ton: .accent(accent)))
                        .disabled(net(codeAmi).isEmpty || enCours)
                }
                .padding(14)
                // On corrige le code : l'erreur ne cache plus le champ.
                .onChange(of: codeAmi) { if modele.avis?.erreur == true { modele.taire() } }
            }
        }
    }

    private func demander() {
        guard let invitation = Invitation(codeAmi), !enCours else { return }
        tenter {
            let reponse = switch invitation {
            case .lien(let jeton): "\(try await social.accepterInvitation(jeton)) et toi, vous êtes amis !"
            case .code(let code): try await social.demanderAmi(code: code) ? "Vous êtes amis !" : "Demande envoyée. Ton ami doit encore l'accepter."
            }
            codeAmi = ""   // en cas d'erreur, il reste là pour être corrigé
            return reponse
        }
    }

    // MARK: - Outils

    private func net(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func copier(_ texte: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(texte, forType: .string)
    }

    /// Un appel au serveur : la réponse à montrer, ou la raison de l'échec.
    private func tenter(_ action: @escaping @MainActor () async throws -> String?) {
        enCours = true
        modele.taire()
        Task {
            do {
                if let reponse = try await action() { modele.dire(reponse) }
            } catch {
                modele.dire((error as? ErreurReseau ?? .inattendue).phrase, erreur: true)
            }
            enCours = false
        }
    }
}

/// La créature d'un ami sur un fond de sa couleur (les sombres restent visibles sur la nuit).
private struct PortraitAmi: View {
    let creature: CreatureAmie

    var body: some View {
        let couleur = StyleNuit.couleur(creature.couleur.teinte)
        PortraitCreature(creature, taille: 46)
            .background(LinearGradient(colors: [couleur.opacity(0.65), couleur.opacity(0.3)], startPoint: .top, endPoint: .bottom),
                        in: RoundedRectangle(cornerRadius: 11))
    }
}

/// Un champ de texte dans le style de nuit.
struct ChampNuit: View {
    let titre: String
    @Binding var texte: String
    let max: Int
    let valider: () -> Void

    init(_ titre: String, texte: Binding<String>, max: Int, valider: @escaping () -> Void) {
        (self.titre, _texte, self.max, self.valider) = (titre, texte, max, valider)
    }

    var body: some View {
        TextField(titre, text: $texte, prompt: Text(titre).foregroundStyle(StyleNuit.doux.opacity(0.65)))
            .textFieldStyle(.plain)
            .font(StyleNuit.police(13, .medium))
            .padding(.horizontal, 11)
            .frame(height: 30)
            .background(StyleNuit.fond.opacity(0.9), in: RoundedRectangle(cornerRadius: StyleNuit.rayonControle))
            .overlay(RoundedRectangle(cornerRadius: StyleNuit.rayonControle).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
            .onChange(of: texte) { if texte.count > max { texte = String(texte.prefix(max)) } }
            .onSubmit(valider)
    }
}
