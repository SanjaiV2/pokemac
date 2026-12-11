// Identifiant d'app → catégorie.
// TABLE PROVISOIRE (quelques apps courantes) : la vraie table (~300 apps, fichier
// livré avec l'app) arrive avec la tâche B2. Seul ce fichier changera.

import Foundation

enum ClassificateurApp {
    static func categorie(de identifiant: String?) -> CategorieApp {
        guard let identifiant else { return .inconnue }
        return table[identifiant] ?? .inconnue
    }

    private static let table: [String: CategorieApp] = [
        // Code
        "com.apple.dt.Xcode": .code,
        "com.microsoft.VSCode": .code,
        "com.todesktop.230313mzl4w4u92": .code, // Cursor
        "com.apple.Terminal": .code,
        "com.googlecode.iterm2": .code,
        "dev.zed.Zed": .code,
        // Navigation
        "com.apple.Safari": .navigation,
        "com.google.Chrome": .navigation,
        "org.mozilla.firefox": .navigation,
        "company.thebrowser.Browser": .navigation, // Arc
        "com.brave.Browser": .navigation,
        // Vidéo
        "com.apple.TV": .video,
        "org.videolan.vlc": .video,
        "com.apple.QuickTimePlayerX": .video,
        // Musique
        "com.apple.Music": .musique,
        "com.spotify.client": .musique,
        // Messages
        "com.apple.MobileSMS": .messages,
        "com.apple.mail": .messages,
        "com.tinyspeck.slackmacgap": .messages,
        "net.whatsapp.WhatsApp": .messages,
        "ru.keepcoder.Telegram": .messages,
        "com.hnc.Discord": .messages,
        // Créa
        "com.figma.Desktop": .crea,
        "com.adobe.Photoshop": .crea,
        "com.apple.FinalCut": .crea,
        "com.apple.logic10": .crea,
        // Bureautique
        "com.apple.iWork.Pages": .bureautique,
        "com.apple.iWork.Numbers": .bureautique,
        "com.apple.iWork.Keynote": .bureautique,
        "com.microsoft.Word": .bureautique,
        "com.microsoft.Excel": .bureautique,
        "com.microsoft.Powerpoint": .bureautique,
        "notion.id": .bureautique,
        "com.apple.Notes": .bureautique,
        // Jeu
        "com.valvesoftware.steam": .jeu,
        // Réunion
        "us.zoom.xos": .reunion,
        "com.microsoft.teams": .reunion,
        "com.microsoft.teams2": .reunion,
        "com.apple.FaceTime": .reunion,
        "com.cisco.webexmeetingsapp": .reunion,
        // Finder / Réglages
        "com.apple.finder": .finderReglages,
        "com.apple.systempreferences": .finderReglages,
    ]
}
