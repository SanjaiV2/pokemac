// Les notifications de macOS, éteintes par défaut : seulement pour un mot reçu pendant que la créature
// est cachée. Le texte du mot n'y est jamais (il serait lisible sur l'écran verrouillé).

import UserNotifications

enum NotificationsMac {
    /// Demande la permission de macOS ; faux si elle est refusée.
    static func demander() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func annoncer(_ mots: [Message]) {
        guard let premier = mots.first else { return }
        let contenu = UNMutableNotificationContent()
        contenu.title = mots.count == 1 ? "Un mot de \(premier.expediteur.pseudo)" : "\(mots.count) mots t'attendent"
        contenu.body = "Ta créature le garde pour toi, en bas de l'écran."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: premier.id.uuidString, content: contenu, trigger: nil))
    }
}
