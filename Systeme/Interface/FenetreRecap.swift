// « Le petit journal » du dimanche : une page de journal carrée, à garder ou à partager.
// Que des chiffres : ni nom d'app, ni nom d'ami (règle d'or 4).

import AppKit
import SwiftUI

final class FenetreRecap {
    private var fenetre: NSWindow?

    func ouvrir(_ recap: Recap, creature: ContenuFiche) {
        fenetre?.close()
        let taille = VueRecap.taille
        let fenetre = NSWindow(contentRect: CGRect(origin: .zero, size: taille),
                               styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        fenetre.title = "Le petit journal de \(creature.nom)"
        fenetre.isReleasedWhenClosed = false
        StyleNuit.configurerFenetre(fenetre, taille: taille)
        fenetre.contentView = StyleNuit.contenu(VueRecap(recap: recap, creature: creature, jour: Date()))
        fenetre.center()
        self.fenetre = fenetre
        NSApp.activate()
        fenetre.makeKeyAndOrderFront(nil)
    }
}

struct VueRecap: View {
    static let taille = CGSize(width: 520, height: 600)
    let recap: Recap
    let creature: ContenuFiche
    let jour: Date
    @State private var copie = false

    private var page: PageJournal { PageJournal(recap: recap, creature: creature, jour: jour) }
    private var accent: Color { StyleNuit.couleur(creature.teinte) }

    var body: some View {
        VStack(spacing: 18) {
            page
                .scaleEffect(440 / PageJournal.cote)
                .frame(width: 440, height: 440)
                .compositingGroup()
                .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
            if let image = Self.image(page) {
                HStack(spacing: 8) {
                    Button(copie ? "Copiée" : "Copier l'image") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.writeObjects([image])
                        copie = true
                    }
                    .buttonStyle(BoutonNuit())
                    ShareLink(item: Image(nsImage: image), preview: SharePreview("Le petit journal de \(creature.nom)", image: Image(nsImage: image))) {
                        Text("Partager…")
                    }
                    .buttonStyle(BoutonNuit(ton: .accent(accent)))
                }
            }
        }
        .padding(.top, 30)
        .frame(width: Self.taille.width, height: Self.taille.height)
        .fondFenetreNuit()
    }

    /// 1080 × 1080 pixels.
    static func image(_ page: PageJournal) -> NSImage? {
        let rendu = ImageRenderer(content: page)
        rendu.scale = 2
        return rendu.nsImage
    }
}

struct PageJournal: View {
    static let cote: CGFloat = 540
    let recap: Recap
    let creature: ContenuFiche
    let jour: Date

    private static let encre = Color(red: 0.16, green: 0.14, blue: 0.22)
    private var accent: Color { StyleNuit.couleur(creature.teinte) }

    var body: some View {
        VStack(spacing: 0) {
            Text("Le Petit Journal de \(creature.nom)")
                .font(.system(size: 34, weight: .black, design: .serif))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text("La semaine du \(semaine)")
                .font(.system(size: 15, design: .serif))
                .padding(.top, 4)
            VStack(spacing: 3) {
                Rectangle().frame(height: 3)
                Rectangle().frame(height: 1)
            }
            .padding(.top, 12)
            HStack(alignment: .top, spacing: 24) {
                VStack(spacing: 10) {
                    ZStack(alignment: .bottom) {
                        LinearGradient(colors: [accent.opacity(0.75), accent.opacity(0.3)], startPoint: .top, endPoint: .bottom)
                        Rectangle().fill(Self.encre.opacity(0.18)).frame(height: 34)
                        PortraitCreature(espece: creature.espece, couleur: accent, taille: 170, anime: false,
                                         objets: creature.objetsPortes, adulte: creature.adulte)
                            .padding(.bottom, 14)
                    }
                    .frame(width: 190, height: 236)
                    .clipped()
                    .border(Self.encre, width: 2)
                    Text("\(creature.nom), \(creature.joursActifs) \(creature.joursActifs > 1 ? "jours" : "jour") à tes côtés")
                        .font(.system(size: 13, design: .serif))
                        .italic()
                        .multilineTextAlignment(.center)
                        .frame(width: 190)
                }
                VStack(alignment: .leading, spacing: 15) {
                    ForEach(Array(recap.lignes.enumerated()), id: \.offset) { rang, ligne in
                        HStack(alignment: .firstTextBaseline, spacing: 11) {
                            Text(ligne.emoji).font(.system(size: rang == 0 ? 25 : 20)).frame(width: 30)
                            Text(ligne.texte)
                                .font(.system(size: rang == 0 ? 24 : 17, weight: rang == 0 ? .bold : .regular, design: .serif))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, 24)
            Spacer(minLength: 0)
            Rectangle().frame(height: 1)
            Text("PokéMac").font(.system(size: 13, weight: .semibold, design: .serif)).padding(.top, 9)
        }
        .foregroundStyle(Self.encre)
        .padding(34)
        .frame(width: Self.cote, height: Self.cote)
        .background(Color(red: 0.95, green: 0.94, blue: 0.91))
        .environment(\.colorScheme, .light)
    }

    private var semaine: String {
        let debut = Calendar.current.date(byAdding: .day, value: -6, to: jour) ?? jour
        let style = Date.FormatStyle(locale: Locale(identifier: "fr_FR")).day().month(.wide)
        return "\(debut.formatted(style)) au \(jour.formatted(style))"
    }
}
