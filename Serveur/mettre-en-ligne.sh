#!/bin/bash
# Met le serveur de la V2 en ligne sur Supabase (offre gratuite), ou le met à jour :
#     Serveur/mettre-en-ligne.sh
# Il faut : brew install supabase/tap/supabase, puis `supabase login`.
#
# Le script demande avant de créer quoi que ce soit. Il ne touche qu'au projet nommé « pokemac ».
# Seule la clé PUBLIQUE est écrite dans Reseau/Serveur.json : elle peut aller sur GitHub.
set -euo pipefail
cd "$(dirname "$0")"
nom="pokemac"
region="${REGION:-eu-west-3}"   # Paris
json() { python3 -I -c "import json,sys; d=json.load(sys.stdin); $1"; }
ref_du_projet() { supabase projects list -o json | json "print(next((p.get('ref') or p['id'] for p in d if p['name']=='$nom'), ''))"; }
etat_du_projet() { supabase projects list -o json | json "print(next((p['status'] for p in d if p['name']=='$nom'), ''))"; }

command -v supabase >/dev/null || { echo "Il manque l'outil : brew install supabase/tap/supabase"; exit 1; }
ref="$(ref_du_projet)" || { echo "Connecte-toi d'abord : supabase login"; exit 1; }

if [ -z "$ref" ]; then
    supabase orgs list
    read -r -p "Identifiant de l'organisation (offre gratuite !) où créer « $nom » : " organisation
    read -r -p "Créer le projet « $nom » à $region dans cette organisation ? (o/N) " reponse
    [ "$reponse" = "o" ] || { echo "Rien n'a été créé."; exit 0; }
    # Mot de passe tiré au hasard et gardé nulle part : il se change sur le site de Supabase si besoin.
    SUPABASE_DB_PASSWORD="$(openssl rand -hex 24)"
    export SUPABASE_DB_PASSWORD
    supabase projects create "$nom" --org-id "$organisation" --db-password "$SUPABASE_DB_PASSWORD" --region "$region" --yes   # accord déjà donné juste au-dessus
    ref="$(ref_du_projet)"
fi

echo "Projet $ref : j'attends qu'il soit prêt…"
for _ in $(seq 60); do
    etat="$(etat_du_projet)"
    [ "$etat" = "ACTIVE_HEALTHY" ] && break
    [ "$etat" = "INACTIVE" ] && { echo "Il est en pause : relance-le sur https://supabase.com/dashboard/project/$ref"; exit 1; }
    sleep 5
done
[ "$etat" = "ACTIVE_HEALTHY" ] || { echo "Toujours pas prêt ($etat). Relance ce script plus tard."; exit 1; }

supabase link --project-ref "$ref"
supabase db push --remote="$ref"        # les tables et les fonctions (sans --remote : base locale !)
supabase config push --remote="$ref"    # les comptes anonymes

supabase projects api-keys --remote="$ref" -o json | REF="$ref" python3 -I -c '
import json, os, sys
cles = json.load(sys.stdin)
publique = next((c["api_key"] for c in cles if c.get("type") == "publishable"), None) \
    or next((c["api_key"] for c in cles if c.get("name") == "anon"), None)
if not publique:
    sys.exit("Pas de clé publique trouvée : rien écrit.")
with open("../Reseau/Serveur.json", "w") as f:
    json.dump({"adresse": "https://" + os.environ["REF"] + ".supabase.co", "cle": publique}, f, indent=2)
    f.write("\n")
'
echo "C'est en ligne. Reseau/Serveur.json est rempli : recompile l'app."
