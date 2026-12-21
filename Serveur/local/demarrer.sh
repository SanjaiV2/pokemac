#!/bin/bash
# Un faux Supabase sur ce Mac (Postgres + PostgREST), jetable, pour essayer la V2 sans rien mettre en ligne :
#     Serveur/local/demarrer.sh            → http://127.0.0.1:54321, Ctrl+C pour arrêter
# Il faut : brew install postgresql@18 postgrest (une autre version de postgresql, 14 ou plus, marche aussi)
set -euo pipefail
ici="$(cd "$(dirname "$0")" && pwd)"
port="${1:-54321}"
export LC_ALL=C.UTF-8   # sans langue définie, Postgres refuse de démarrer sur macOS
# Postgres 18 de préférence, sinon ce qui est installé (14 et plus suffisent).
for version in 18 17 16 15 14; do
    if brew --prefix "postgresql@$version" >/dev/null 2>&1 && [ -d "$(brew --prefix "postgresql@$version")/bin" ]; then
        export PATH="$(brew --prefix "postgresql@$version")/bin:$PATH"; break
    fi
done
dossier="$(mktemp -d /tmp/pokemac-serveur.XXXXXX)"
processus=()
arreter() {
    for p in "${processus[@]:-}"; do [ -n "$p" ] && kill "$p" 2>/dev/null || true; done
    pg_ctl -D "$dossier/base" -m immediate stop >/dev/null 2>&1 || true
    rm -rf "$dossier"
}
trap arreter EXIT INT TERM

initdb -D "$dossier/base" -U postgres -A trust >/dev/null
pg_ctl -D "$dossier/base" -o "-k $dossier -c listen_addresses=''" -l "$dossier/postgres.log" -w start >/dev/null
base="postgresql://postgres@/postgres?host=$dossier"
psql "$base" -qv ON_ERROR_STOP=1 -f "$ici/faux-supabase.sql"
for migration in "$ici"/../supabase/migrations/*.sql; do psql "$base" -qv ON_ERROR_STOP=1 -f "$migration"; done

export SECRET_LOCAL="$(openssl rand -hex 32)"
PGRST_DB_URI="postgresql://authenticator@/postgres?host=$dossier" PGRST_DB_SCHEMAS=public PGRST_DB_ANON_ROLE=anon \
    PGRST_JWT_SECRET="$SECRET_LOCAL" PGRST_SERVER_HOST=127.0.0.1 PGRST_SERVER_PORT="$((port + 1))" \
    postgrest > "$dossier/postgrest.log" 2>&1 &
processus+=($!)
python3 "$ici/passerelle.py" "$port" "$((port + 1))" "$base" &
processus+=($!)
echo "$base" > "$ici/../../.build/serveur-local" 2>/dev/null || true
echo "Serveur local prêt : http://127.0.0.1:$port"
wait
