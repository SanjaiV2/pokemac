"""Essais des fonctions du serveur, contre Serveur/local/demarrer.sh :  python3 Serveur/local/essais.py"""
import json, subprocess, sys, urllib.error, urllib.request, uuid
from pathlib import Path

URL = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:54321"
BASE = (Path(__file__).resolve().parents[2] / ".build/serveur-local").read_text().strip()


def sql(requete):
    return subprocess.run(["psql", BASE, "-qtAc", requete], capture_output=True, text=True, check=True).stdout.strip()


def appeler(chemin, corps, jeton=None):
    entetes = {"Content-Type": "application/json"}
    if jeton:
        entetes["Authorization"] = f"Bearer {jeton}"
    requete = urllib.request.Request(URL + chemin, json.dumps(corps).encode(), entetes, method="POST")
    try:
        with urllib.request.urlopen(requete) as r:
            texte = r.read()
            return json.loads(texte) if texte else None
    except urllib.error.HTTPError as e:
        return {"erreur": json.loads(e.read() or b"{}").get("message")}


class Compte:
    def __init__(self, pseudo, espece="codeur", profil=True):
        self.pseudo, self.jeton = pseudo, appeler("/auth/v1/signup", {})["access_token"]
        self.creature = {"nom": pseudo + "ou", "espece": espece, "teinte": "bleu", "brillante": False, "stade": "jeune", "objets": []}
        if profil:
            p = self.rpc("creer_profil", pseudo=pseudo, creature=self.creature)
            self.id, self.code = p["id"], p["code"]

    def rpc(self, fonction, **parametres):
        return appeler(f"/rest/v1/rpc/{fonction}", parametres, self.jeton)

    def battre(self, presence="enLigne", **reste):
        return self.rpc("battement", presence=presence, **reste)


essais = 0


def verifier(quoi, condition, vu=None):
    global essais
    essais += 1
    if not condition:
        sys.exit(f"✗ {quoi} — vu : {vu}")
    print("✓", quoi)


def erreur(quoi, reponse, attendue):
    verifier(quoi, isinstance(reponse, dict) and reponse.get("erreur") == attendue, reponse)


a, b, c = Compte("Hariz"), Compte("Sanjai", "bavard"), Compte("Intrus")

# Amis
verifier("code ami au bon format", len(a.code) == 7 and a.code[3] == "-", a.code)
verifier("code inconnu refusé", a.rpc("demander_ami", code="ZZZ-ZZZ") == "code_inconnu")
erreur("on ne s'ajoute pas soi-même", a.rpc("demander_ami", code=a.code), "cest_toi")
verifier("demande envoyée (minuscules, sans tiret)", a.rpc("demander_ami", code=b.code.replace("-", "").lower()) == "demande")
verifier("pas encore amis", a.battre()["amis"] == [])
verifier("B voit la demande", [d["pseudo"] for d in b.battre()["demandes"]] == ["Hariz"])
erreur("A ne peut pas accepter sa propre demande", a.rpc("repondre_demande", ami=b.id, accepter=True), "demande_inconnue")
verifier("B accepte", b.rpc("repondre_demande", ami=a.id, accepter=True) is None)
vu = a.battre()
verifier("amis des deux côtés", [x["pseudo"] for x in vu["amis"]] == ["Sanjai"] and [x["pseudo"] for x in b.battre()["amis"]] == ["Hariz"])
verifier("A apprend que B a accepté", [s["type"] for s in vu["signaux"]] == ["ami"])
verifier("un signal revient tant qu'il n'est pas confirmé", len(a.battre()["signaux"]) == 1)
verifier("confirmé, il disparaît", a.battre(recus=[vu["signaux"][0]["id"]])["signaux"] == [])

# Présence
verifier("B est en ligne", a.battre()["amis"][0]["presence"] == "enLigne")
b.battre("nePasDeranger")
verifier("ne pas déranger visible", a.battre()["amis"][0]["presence"] == "nePasDeranger")
b.battre("horsLigne")
verifier("départ immédiat", a.battre()["amis"][0]["presence"] == "horsLigne")
b.battre()
sql(f"update prive.profils set vu_le = now() - interval '46 seconds' where id = '{b.id}'")
verifier("hors ligne sans signal depuis 45 s", a.battre()["amis"][0]["presence"] == "horsLigne")
b.rpc("maj_profil", pseudo="Sanjai", creature=b.creature, statut="en exam", fantome=True)
sql(f"update prive.profils set vu_public = now() - interval '2 hours' where id = '{b.id}'")
b.battre()
fantome = a.battre()["amis"][0]
verifier("mode fantôme : hors ligne, et l'heure de passage ne trahit rien",
         fantome["presence"] == "horsLigne" and fantome["vu_le"] < int(sql("select extract(epoch from now())::int")) - 7000, fantome)
verifier("statut visible", fantome["statut"] == "en exam")
erreur("toc-toc refusé si l'ami est absent", a.rpc("toc_toc", ami=b.id), "ami_absent")
b.rpc("maj_profil", pseudo="Sanjai", creature=b.creature, statut=None, fantome=False)
b.battre()

# Mots
m = str(uuid.uuid4())
mot = dict(id=m, a=b.id, texte="  Salut !  ", papier="avion", emoji="🎉")
verifier("mot en direct", a.rpc("envoyer_message", **mot) == "direct")
verifier("le même envoi ne fait pas de doublon", a.rpc("envoyer_message", **mot) == "direct" and len(b.battre()["messages"]) == 1)
recu = b.battre()["messages"][0]
verifier("mot reçu", (recu["texte"], recu["papier"], recu["emoji"], recu["de"]["pseudo"]) == ("Salut !", "avion", "🎉", "Hariz"), recu)
b.battre(messages_recus=[m])
verifier("A sait qu'il est livré", [s["type"] for s in a.battre()["signaux"]] == ["livre"])
verifier("toujours là tant qu'il n'est pas lu", len(b.battre()["messages"]) == 1)
c.rpc("lire_message", id=m)
verifier("un autre compte ne peut pas le marquer lu", len(b.battre()["messages"]) == 1)
erreur("un autre compte ne peut pas le signaler", c.rpc("signaler", message=m), "message_efface")
b.rpc("lire_message", id=m)
verifier("lu : il ne revient plus", b.battre()["messages"] == [])
verifier("A sait qu'il est lu", [s["type"] for s in a.battre()["signaux"]] == ["livre", "lu"])
avant = int(sql("select count(*) from prive.signalements where texte = 'Salut !'"))
b.rpc("signaler", message=m)
verifier("signalement gardé", int(sql("select count(*) from prive.signalements where texte = 'Salut !'")) == avant + 1)
sql("update prive.messages set lu_le = now() - interval '11 minutes'")
a.battre()
verifier("le texte lu est effacé du serveur", sql("select count(*) from prive.messages") == "0")
erreur("un inconnu ne peut pas écrire", c.rpc("envoyer_message", **{**mot, "id": str(uuid.uuid4())}), "pas_ami")
erreur("mot vide refusé", a.rpc("envoyer_message", **{**mot, "id": str(uuid.uuid4()), "texte": " ", "emoji": None}), "mot_invalide")
erreur("mot trop long refusé", a.rpc("envoyer_message", **{**mot, "id": str(uuid.uuid4()), "texte": "x" * 281}), "mot_invalide")
b.battre("nePasDeranger")
verifier("ne pas déranger : dans sa boîte", a.rpc("envoyer_message", **{**mot, "id": str(uuid.uuid4())}) == "boite")
b.battre()
resultats = [a.rpc("envoyer_message", **{**mot, "id": str(uuid.uuid4())}) for _ in range(29)]
erreur("31e mot de l'heure refusé", resultats[-1], "trop_vite")
verifier("les 30 premiers passent", resultats[-2] == "direct")
sql("update prive.messages set envoye_le = now() - interval '31 days'")
verifier("effacé après 30 jours", b.battre()["messages"] == [])

sql(f"insert into prive.messages (id, de, a, texte, papier) select gen_random_uuid(), '{a.id}', '{b.id}', 'n' || n, 'avion' from generate_series(1, 60) n")
verifier("50 mots à la fois au plus", len(b.battre()["messages"]) == 50)
sql("delete from prive.messages")

# Deviner un code
devin = Compte("Devin")
verifier("20 mauvais codes", all(devin.rpc("demander_ami", code="ZZZ-ZZZ") == "code_inconnu" for _ in range(20)))
erreur("au 21e, il faut attendre", devin.rpc("demander_ami", code=a.code), "trop_vite")

# Réactions et toc-toc
b.rpc("reagir", ami=a.id, message=m, reaction="coeur")
verifier("réaction reçue", a.battre()["signaux"][-1]["donnees"] == {"message": m, "reaction": "coeur"})
verifier("toc-toc", a.rpc("toc_toc", ami=b.id) is None)
erreur("un seul toutes les 5 minutes", a.rpc("toc_toc", ami=b.id), "trop_vite")
verifier("toc-toc reçu", [s["type"] for s in b.battre()["signaux"]][-1] == "toctoc")
erreur("pas de toc-toc à un inconnu", c.rpc("toc_toc", ami=b.id), "pas_ami")

# Stade
a.rpc("maj_profil", pseudo="Hariz", creature={**a.creature, "stade": "adulte", "secret": "x"}, statut=None, fantome=False)
s = b.battre()["signaux"][-1]
verifier("les amis apprennent le passage de stade", (s["type"], s["donnees"]) == ("stade", {"stade": "adulte"}), s)
verifier("un champ inconnu n'est pas gardé", "secret" not in s["de"]["creature"])
erreur("créature inventée refusée", a.rpc("maj_profil", pseudo="Hariz", creature={**a.creature, "espece": "dragon"}, statut=None, fantome=False), "creature_invalide")

# Invitation
jeton = a.rpc("creer_invitation")
verifier("invitation acceptée", c.rpc("accepter_invitation", jeton=jeton) == "Hariz")
verifier("ami ajouté directement", len(a.battre()["amis"]) == 2)
sql("update prive.invitations set expire_le = now() - interval '1 second'")
erreur("invitation périmée", b.rpc("accepter_invitation", jeton=jeton), "invitation_invalide")

# Blocage
a.rpc("retirer_ami", ami=c.id, bloquer=True)
verifier("bloqué : il ne voit plus rien", c.battre()["amis"] == [])
verifier("bloqué : le code ami a l'air inconnu", c.rpc("demander_ami", code=a.code) == "code_inconnu")

# Voyage
sql(f"update prive.profils set vu_le = now() - interval '10 hours' where id = '{b.id}'")
croisements = 0
for _ in range(40):
    sql("delete from prive.rencontres")
    r = a.battre() and appeler("/rest/v1/rpc/retour_voyage", {"debut": sql("select now() - interval '9 hours'")}, a.jeton)
    croisements += bool(r and r["nom"] == "Sanjaiou")
verifier("une rencontre de temps en temps", 3 < croisements < 30, croisements)
sql(f"delete from prive.rencontres; insert into prive.rencontres values ('{b.id}', '{a.id}')")
r = appeler("/rest/v1/rpc/retour_voyage", {"debut": sql("select now() - interval '9 hours'")}, b.jeton)
verifier("la rencontre est la même pour les deux", r and r["nom"] == "Harizou", r)
verifier("pas de voyage pour une courte absence",
         appeler("/rest/v1/rpc/retour_voyage", {"debut": sql("select now() - interval '1 hour'")}, a.jeton) is None)

# Visites en direct (V3)
a.battre(); b.battre()
erreur("pas de visite chez un inconnu", c.rpc("demander_visite", ami=a.id), "pas_ami")
v = a.rpc("demander_visite", ami=b.id)
verifier("visite demandée", isinstance(v, str) and len(v) == 36, v)
erreur("une seule visite à la fois", a.rpc("demander_visite", ami=b.id), "deja_en_visite")
vue = b.battre()
verifier("l'hôte reçoit la demande (signal « visite »)", [s["donnees"]["visite"] for s in vue["signaux"] if s["type"] == "visite"] == [v], vue["signaux"])
b.battre(recus=[s["id"] for s in vue["signaux"]])
verifier("tant qu'on n'a pas répondu : demandée", a.rpc("etat_visite", visite=v)["etat"] == "demandee")
erreur("le visiteur ne peut pas accepter sa propre demande", a.rpc("repondre_visite", visite=v, accepter=True), "visite_inconnue")
erreur("un inconnu ne voit pas la visite", c.rpc("etat_visite", visite=v), "visite_inconnue")
r = b.rpc("repondre_visite", visite=v, accepter=True)
verifier("acceptée : en cours, côté hôte", r["etat"] == "en_cours" and r["role"] == "hote" and r["ami"]["pseudo"] == "Hariz", r)
verifier("côté visiteur : en cours, sans état de l'ami encore",
         (lambda x: x["etat"] == "en_cours" and x["role"] == "visiteur" and x["autre"] is None)(a.rpc("etat_visite", visite=v)))
r = a.rpc("etat_visite", visite=v, etat={"x": 0.25, "sens": -1, "anim": "marche"})
verifier("le visiteur écrit son état", r["autre"] is None, r)
r = b.rpc("etat_visite", visite=v, etat={"x": 0.8, "sens": 1, "anim": "repos"})
verifier("l'hôte lit l'état du visiteur",
         r["autre"]["x"] == 0.25 and r["autre"]["sens"] == -1 and r["autre"]["anim"] == "marche" and r["autre"]["age"] < 5, r)
verifier("le visiteur lit l'état de l'hôte", a.rpc("etat_visite", visite=v)["autre"]["x"] == 0.8)
erreur("position hors de l'écran refusée", a.rpc("etat_visite", visite=v, etat={"x": 1.5}), "etat_invalide")
erreur("animation bizarre refusée", a.rpc("etat_visite", visite=v, etat={"x": 0.5, "anim": "x; drop table"}), "etat_invalide")
erreur("état sans position refusé", a.rpc("etat_visite", visite=v, etat={"anim": "repos"}), "etat_invalide")
a.rpc("etat_visite", visite=v, etat={"x": 0.3, "mot": "secret", "sens": 1, "anim": "repos"})
verifier("rien d'autre que x, sens et anim n'est gardé", set(b.rpc("etat_visite", visite=v)["autre"].keys()) == {"x", "sens", "anim", "age"})
verifier("la visite survit à un redémarrage (ma_visite)", a.rpc("ma_visite")["id"] == v and b.rpc("ma_visite")["role"] == "hote")
b.rpc("terminer_visite", visite=v)
fin = a.rpc("etat_visite", visite=v)
verifier("rentrée : finie des deux côtés", fin["etat"] == "finie" and fin["raison"] == "rentre", fin)
verifier("plus de visite en cours", a.rpc("ma_visite") is None)
# Refus, expiration, ami parti, inactivité
v = a.rpc("demander_visite", ami=b.id)
b.rpc("repondre_visite", visite=v, accepter=False)
verifier("refusée : le visiteur le voit", (lambda x: x["etat"] == "finie" and x["raison"] == "refusee")(a.rpc("etat_visite", visite=v)))
v = a.rpc("demander_visite", ami=b.id)
sql(f"update prive.visites set cree_le = now() - interval '61 seconds' where id = '{v}'")
verifier("sans réponse en 60 s : expirée", (lambda x: x["etat"] == "finie" and x["raison"] == "expiree")(a.rpc("etat_visite", visite=v)))
verifier("répondre à une demande expirée ne la rouvre pas", b.rpc("repondre_visite", visite=v, accepter=True)["etat"] == "finie")
v = a.rpc("demander_visite", ami=b.id)
b.rpc("repondre_visite", visite=v, accepter=True)
sql(f"update prive.profils set vu_le = now() - interval '46 seconds' where id = '{b.id}'")
verifier("l'ami part (45 s sans signal) : la visite se ferme",
         (lambda x: x["etat"] == "finie" and x["raison"] == "hors_ligne")(a.rpc("etat_visite", visite=v)))
b.battre()
v = a.rpc("demander_visite", ami=b.id)
b.rpc("repondre_visite", visite=v, accepter=True)
sql(f"update prive.visites set activite = now() - interval '31 minutes' where id = '{v}'")
verifier("30 minutes sans activité : elle finit",
         (lambda x: x["etat"] == "finie" and x["raison"] == "inactive")(b.rpc("etat_visite", visite=v)))
b.battre("absent")
erreur("pas de visite chez un ami absent", a.rpc("demander_visite", ami=b.id), "ami_absent")
b.battre("nePasDeranger")
erreur("pas de visite chez un ami qui ne veut pas être dérangé", a.rpc("demander_visite", ami=b.id), "ami_absent")
b.battre()
for _ in range(12):
    w = a.rpc("demander_visite", ami=b.id)
    if isinstance(w, dict): break
    a.rpc("terminer_visite", visite=w)
verifier("pas plus de 10 demandes par heure", isinstance(w, dict) and w["erreur"] == "trop_vite", w)
sql("delete from prive.envois where genre = 'visite'")
sql("update prive.visites set etat = 'finie', fin = now() where etat <> 'finie'")
verifier("les tables des visites ne sont pas visibles par l'app",
         sql("select count(*) from pg_class c where relname = 'visites' and (has_table_privilege('authenticated', c.oid, 'select') or has_table_privilege('anon', c.oid, 'select'))") == "0")
for interne in ("nettoyer_visites", "vue_visite", "etat_propre"):
    verifier(f"fonction interne {interne} inaccessible", "erreur" in (a.rpc(interne) or {}))
verifier("sans compte : visites refusées", "erreur" in (appeler("/rest/v1/rpc/ma_visite", {}) or {}))

# Récupération sur un autre Mac
a.rpc("maj_profil", pseudo="Hariz", creature=a.creature, statut=None, fantome=False, sauvegarde={"joursActifs": 12})
code = a.rpc("creer_code_secours")
neuf = Compte("Nouveau Mac", profil=False)
erreur("mauvais code de secours", neuf.rpc("recuperer", code="AAAAA-AAAAA-AAAAA-AAAAA"), "code_inconnu")
r = neuf.rpc("recuperer", code=code.lower())
verifier("créature retrouvée, avec ses amis", r["sauvegarde"] == {"joursActifs": 12} and len(neuf.battre()["amis"]) == 1, r)
erreur("l'ancien Mac n'a plus le compte", a.battre(), "sans_profil")
erreur("le code ne sert qu'une fois", Compte("x", profil=False).rpc("recuperer", code=code), "code_inconnu")

# Rien d'accessible sans compte, ni en direct
verifier("sans compte : refusé", "erreur" in (appeler("/rest/v1/rpc/battement", {"presence": "enLigne"}) or {}))
for interne in ("moi", "limiter", "lier", "amis_de"):
    verifier(f"fonction interne {interne} inaccessible", "erreur" in (neuf.rpc(interne) or {}))
verifier("aucune table visible par l'app",
         sql("select count(*) from pg_class c where relkind = 'r' and relnamespace = 'prive'::regnamespace and "
             "(has_table_privilege('authenticated', c.oid, 'select') or has_table_privilege('anon', c.oid, 'select'))") == "0")

# Suppression
neuf.rpc("supprimer_compte")
verifier("compte effacé pour de bon", sql(f"select count(*) from prive.profils where id = '{a.id}'") == "0" and b.battre()["amis"] == [])
print(f"\n{essais} vérifications OK")
