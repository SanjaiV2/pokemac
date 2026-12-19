// Les notifications de macOS, éteintes par défaut : seulement pour un mot reçu pendant que la créature
// est cachée. Le texte du mot n'y est jamais (il serait lisible sur l'écran verrouillé).

import UserNotifications

enum NotificationsMac {
    private static let clics = ClicsNotifications()

    /// Demande la permission de macOS ; faux si elle est refusée.
    static func demander() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Un clic sur la notification ouvre le mot. À brancher dès le lancement : le clic peut avoir lancé l'app.
    static func brancher(surClic: @escaping () -> Void) {
        clics.surClic = surClic
        UNUserNotificationCenter.current().delegate = clics
    }

    static func annoncer(_ mots: [Message]) {
        guard let premier = mots.first else { return }
        let contenu = UNMutableNotificationContent()
        contenu.title = PileDeCourrier.titre(mots)
        contenu.body = "Clique pour le lire, ou retrouve-le plus tard en bas de l'écran."
        if mots.count > 1 { contenu.body = "Clique pour les lire, ou retrouve-les plus tard en bas de l'écran." }
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: premier.id.uuidString, content: contenu, trigger: nil))
    }
}

private final class ClicsNotifications: NSObject, UNUserNotificationCenterDelegate {
    var surClic: () -> Void = {}

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        await MainActor.run { surClic() }
    }
}
