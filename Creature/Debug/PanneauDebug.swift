import AppKit
import SwiftUI

// Outil de test : absent de l'app distribuée (build Release).
#if DEBUG
/// PROVISOIRE (simulation de la partie de B) : un panneau de boutons qui envoie à la créature
/// les événements du Contrat, pour tester sans attendre les capteurs de B.
@MainActor
final class PanneauDebug {
    private var fenetre: NSPanel?
    private let envoyer: (EvenementSysteme) -> Void

    private let envoyerSocial: (EvenementSocial) -> Void

    init(envoyer: @escaping (EvenementSysteme) -> Void, envoyerSocial: @escaping (EvenementSocial) -> Void) {
        self.envoyer = envoyer
        self.envoyerSocial = envoyerSocial
    }

    func ouvrir() {
        if fenetre == nil {
            let panneau = NSPanel(
                contentRect: CGRect(x: 0, y: 0, width: 520, height: 560),
                styleMask: [.titled, .closable, .utilityWindow],
                backing: .buffered,
                defer: false
            )
            panneau.title = "PokéMac — panneau de test (simule B)"
            panneau.isFloatingPanel = true
            panneau.hidesOnDeactivate = false
            panneau.isReleasedWhenClosed = false
            panneau.contentView = NSHostingView(rootView: VuePanneauDebug(envoyer: envoyer, envoyerSocial: envoyerSocial))
            panneau.center()
            fenetre = panneau
        }
        NSApp.activate()
        fenetre?.makeKeyAndOrderFront(nil)
    }
}

private struct VuePanneauDebug: View {
    let envoyer: (EvenementSysteme) -> Void
    let envoyerSocial: (EvenementSocial) -> Void
    @State private var pleinEcran = false
    @State private var reunion = false
    @State private var nePasDeranger = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                section("Amis (faux réseau)") {
                    social("Deux amis là", .amis(FauxAmis.tous))
                    social("Sanjai arrive", .amiConnecte(FauxAmis.tous[0]))
                    social("Nouvel ami", .nouvelAmi(FauxAmis.tous[1]))
                    social("Ami qui grandit", .amiGrandit(FauxAmis.tous[0]))
                    social("Demande d'ami", .demandeAmi(id: UUID(), pseudo: "Léa"))
                    ForEach(Papier.allCases, id: \.self) { papier in
                        Button("Mot : \(papier.rawValue)") { envoyerSocial(.message(FauxAmis.mot(papier))) }
                    }
                    Button("3 mots au retour") { envoyerSocial(.boiteAuxLettres(Papier.allCases.prefix(3).map(FauxAmis.mot))) }
                    social("Toc toc", .tocToc(de: FauxAmis.tous[1]))
                    social("Réaction ❤️", .reaction(.coeur, de: FauxAmis.tous[0]))
                    social("Écrire", .ecrire(a: nil))
                }
                section("Visites en direct (faux réseau)") {
                    social("Il veut venir chez toi", .demandeVisite(id: FauxAmis.visite.id, de: FauxAmis.tous[0]))
                    social("Il est chez toi", .visiteCommence(FauxAmis.visite))
                    social("Tu vas chez lui", .visiteCommence(Visite(id: FauxAmis.visite.id, ami: FauxAmis.tous[0], role: .visiteur)))
                    social("Lui : à gauche", .etatVisite(EtatVisite(x: 0.2, sens: -1, anim: "marche")))
                    social("Lui : au milieu", .etatVisite(EtatVisite(x: 0.5, sens: 1, anim: "repos")))
                    social("Lui : à droite", .etatVisite(EtatVisite(x: 0.85, sens: 1, anim: "marche")))
                    ForEach(ActiviteCommune.allCases, id: \.self) { a in
                        social("Lui : \(a.titre)", .etatVisite(EtatVisite(x: 0.5, sens: 1, anim: a.rawValue)))
                    }
                    social("Refusée", .visiteFinie(FauxAmis.visite, .refusee))
                    social("Fin : rentré", .visiteFinie(FauxAmis.visite, .rentre))
                    social("Fin : parti", .visiteFinie(FauxAmis.visite, .horsLigne))
                }
                section("Voyages, santé, météo") {
                    social("Départ", .departVoyage)
                    ForEach(Destination.allCases, id: \.self) { d in
                        social("Retour : \(d.rawValue)", .retourVoyage(Voyage(destination: d, retourLe: Date(), amiCroise: FauxAmis.tous[0].creature)))
                    }
                    ForEach(RappelSante.allCases, id: \.self) { social("Rappel \($0.rawValue)", .rappel($0)) }
                    social("Pluie", .meteo(.pluie))
                    social("Neige", .meteo(.neige))
                    social("Beau", .meteo(.autre))
                    social("Petit journal", .recapPret)
                }
                section("App au premier plan") {
                    ForEach(CategorieApp.allCases, id: \.self) { categorie in
                        bouton(categorie.rawValue, .appActive(categorie: categorie))
                    }
                }
                section("Batterie") {
                    bouton("18 %", .batterie(niveau: 18, branche: false))
                    bouton("9 %", .batterie(niveau: 9, branche: false))
                    bouton("4 %", .batterie(niveau: 4, branche: false))
                    bouton("Chargeur branché", .batterie(niveau: 40, branche: true))
                    bouton("100 % secteur", .batterie(niveau: 100, branche: true))
                }
                section("Heure") {
                    ForEach(Creneau.allCases, id: \.self) { creneau in
                        bouton(creneau.rawValue, .creneauHoraire(creneau))
                    }
                }
                section("Inactivité") {
                    bouton("2 min", .inactivite(secondes: 120))
                    bouton("5 min", .inactivite(secondes: 300))
                    bouton("10 min", .inactivite(secondes: 600))
                    bouton("Retour", .retourUtilisateur(apresLongueAbsence: false))
                    bouton("Retour après 4 h", .retourUtilisateur(apresLongueAbsence: true))
                }
                section("Système") {
                    bouton("Veille", .veille)
                    bouton("Réveil", .reveil)
                    bouton("Verrouillage", .verrouillage)
                    bouton("Déverrouillage", .deverrouillage)
                }
                section("Modes") {
                    Toggle("Plein écran", isOn: $pleinEcran)
                        .onChange(of: pleinEcran) { envoyer(.pleinEcran(actif: pleinEcran)) }
                    Toggle("Réunion", isOn: $reunion)
                        .onChange(of: reunion) { envoyer(.reunion(actif: reunion)) }
                    Toggle("Ne pas déranger", isOn: $nePasDeranger)
                        .onChange(of: nePasDeranger) { envoyer(.nePasDeranger(actif: nePasDeranger)) }
                }
                section("Micro-réactions") {
                    ForEach(MicroReaction.allCases, id: \.self) { micro in
                        bouton(micro.rawValue, .microReaction(micro))
                    }
                    bouton("frappe rapide", .frappeRapide)
                    bouton("rage clavier", .rageClavier)
                }
            }
            .padding()
        }
        .frame(minWidth: 520, minHeight: 560)
    }

    private func social(_ titre: String, _ evenement: EvenementSocial) -> some View {
        Button(titre) { envoyerSocial(evenement) }
    }

    private func section(_ titre: String, @ViewBuilder contenu: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titre).font(.headline)
            DisposeEnLignes(espacement: 6) { contenu() }
        }
    }

    private func bouton(_ titre: String, _ evenement: EvenementSysteme) -> some View {
        Button(titre) { envoyer(evenement) }
    }
}

/// Deux amis inventés, pour voir les visites sans serveur.
enum FauxAmis {
    static let tous = [
        Ami(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, pseudo: "Sanjai",
            creature: CreatureAmie(nom: "Pixel", espece: .reveur, couleur: Couleur(teinte: .violet, brillante: false),
                                   stade: .adulte, objetsPortes: [.couronne, .echarpe]),
            presence: .enLigne, statut: "en cours 📚", vuLe: Date()),
        Ami(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!, pseudo: "Meena",
            creature: CreatureAmie(nom: "Ruby", espece: .gamer, couleur: Couleur(teinte: .orange, brillante: false),
                                   stade: .jeune, objetsPortes: [.lunettesDeSoleil]),
            presence: .absent, statut: nil, vuLe: Date()),
    ]

    static let visite = Visite(id: UUID(uuidString: "00000000-0000-0000-0000-0000000000a1")!, ami: tous[0], role: .hote)

    static func mot(_ papier: Papier) -> Message {
        Message(id: UUID(), expediteur: tous[0], texte: "Coucou ! On se fait une partie ce soir ? J'apporte les pizzas, toi tu choisis le jeu.",
                papier: papier, emoji: "🍕", envoyeLe: Date())
    }
}

/// Range les boutons en lignes qui passent à la ligne quand il n'y a plus de place.
private struct DisposeEnLignes: Layout {
    let espacement: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let largeurMax = proposal.width ?? 480
        var x: CGFloat = 0, y: CGFloat = 0, hauteurLigne: CGFloat = 0
        for vue in subviews {
            let taille = vue.sizeThatFits(.unspecified)
            if x + taille.width > largeurMax, x > 0 {
                x = 0
                y += hauteurLigne + espacement
                hauteurLigne = 0
            }
            x += taille.width + espacement
            hauteurLigne = max(hauteurLigne, taille.height)
        }
        return CGSize(width: largeurMax, height: y + hauteurLigne)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, hauteurLigne: CGFloat = 0
        for vue in subviews {
            let taille = vue.sizeThatFits(.unspecified)
            if x + taille.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += hauteurLigne + espacement
                hauteurLigne = 0
            }
            vue.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(taille))
            x += taille.width + espacement
            hauteurLigne = max(hauteurLigne, taille.height)
        }
    }
}
#endif
