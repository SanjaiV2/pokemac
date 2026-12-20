// Téléchargement fini → micro-réaction `telechargement` (bonus, éteint par défaut).
// On surveille le dossier Téléchargements : combien de fichiers finis, et si l'un d'eux est nouveau.
// Leurs noms servent à reconnaître un fichier encore en cours ; ils ne sont ni gardés ni montrés.

import Foundation

final class CapteurTelechargements: Capteur {
    private let emettre: Emetteur
    private var source: DispatchSourceFileSystemObject?
    private var suivi = SuiviTelechargements()
    private let dossier = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first

    init(emettre: @escaping Emetteur) {
        self.emettre = emettre
    }

    func demarrer() {
        guard source == nil, let dossier else { return }
        let descripteur = open(dossier.path(percentEncoded: false), O_EVTONLY)
        guard descripteur >= 0 else { return }
        _ = suivi.observer(contenu())   // ce qui est déjà là ne compte pas
        let s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descripteur, eventMask: .write, queue: .main)
        s.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.suivi.observer(self.contenu()) else { return }
                self.emettre(.microReaction(.telechargement))
            }
        }
        s.setCancelHandler { close(descripteur) }
        s.resume()
        source = s
    }

    func arreter() {
        source?.cancel()
        source = nil
        suivi = SuiviTelechargements()
    }

    private func contenu() -> Set<String> {
        guard let dossier else { return [] }
        return Set((try? FileManager.default.contentsOfDirectory(atPath: dossier.path(percentEncoded: false))) ?? [])
    }
}

/// Reconnaît un fichier fini qui vient d'arriver (logique pure).
struct SuiviTelechargements {
    private static let enCours = ["crdownload", "download", "part", "partial", "opdownload", "tmp"]
    private var finis: Set<Int>?

    /// Vrai si un nouveau fichier complet est apparu depuis le dernier appel.
    mutating func observer(_ noms: Set<String>) -> Bool {
        let maintenant = Set(noms.filter { nom in
            !nom.hasPrefix(".") && !Self.enCours.contains((nom as NSString).pathExtension.lowercased())
        }.map(\.hashValue))
        defer { finis = maintenant }
        guard let finis else { return false }
        return !maintenant.subtracting(finis).isEmpty
    }
}
