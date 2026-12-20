-- PokéMac V3 : les visites en direct.
--
-- Une visite lie deux amis : `visiteur` demande à aller voir `hote`, qui accepte ou refuse. Tant qu'elle
-- dure, chacun écrit l'état de SA créature (où elle est, ce qu'elle fait) et lit celui de l'autre : le serveur
-- ne garde que le dernier état de chacun, jamais d'historique. Il ne relaie que la position (en part d'écran,
-- de 0 à 1), le sens et un mot d'animation : rien de ce que l'un fait sur son Mac.
--
-- Comme en V2, les tables sont dans `prive` et l'app ne passe que par des fonctions de `public` qui
-- vérifient à chaque fois qui parle et l'amitié. Les erreurs sont des mots-clés.

create table prive.visites (
    id          uuid primary key default gen_random_uuid(),
    visiteur    uuid not null references prive.profils (id) on delete cascade,
    hote        uuid not null references prive.profils (id) on delete cascade,
    etat        text not null default 'demandee' check (etat in ('demandee', 'en_cours', 'finie')),
    raison      text,                                  -- refusee, expiree, rentre, hors_ligne, inactive
    cree_le     timestamptz not null default now(),
    debut       timestamptz,
    fin         timestamptz,
    activite    timestamptz not null default now(),    -- la dernière interaction (30 minutes sans rien : elle finit)
    etat_visiteur jsonb,
    maj_visiteur  timestamptz,
    etat_hote     jsonb,
    maj_hote      timestamptz,
    check (visiteur <> hote)
);
create index visites_visiteur on prive.visites (visiteur) where etat <> 'finie';
create index visites_hote on prive.visites (hote) where etat <> 'finie';
create index visites_fin on prive.visites (fin) where etat = 'finie';
alter table prive.visites enable row level security;

-- ------------------------------------------------------------------ Outils internes

-- Ferme ce qui doit l'être : une demande restée sans réponse, un ami parti, une visite sans activité.
create function prive.nettoyer_visites() returns void
language plpgsql security definer set search_path = '' as $$
begin
    update prive.visites set etat = 'finie', raison = 'expiree', fin = now()
        where etat = 'demandee' and cree_le < now() - interval '60 seconds';
    update prive.visites v set etat = 'finie', raison = 'hors_ligne', fin = now()
        where v.etat = 'en_cours' and exists (
            select 1 from prive.profils p
            where p.id in (v.visiteur, v.hote) and (p.vu_le < now() - interval '45 seconds' or p.presence = 'horsLigne'));
    update prive.visites set etat = 'finie', raison = 'inactive', fin = now()
        where etat = 'en_cours' and activite < now() - interval '30 minutes';
    delete from prive.visites where etat = 'finie' and fin < now() - interval '1 hour';
end $$;

-- Ce que l'un des deux voit d'une visite : où elle en est, qui est l'ami, et le dernier état de l'ami.
create function prive.vue_visite(v prive.visites, moi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
    suis_hote boolean := (v.hote = moi);
    autre prive.profils;
    son_etat jsonb := case when suis_hote then v.etat_visiteur else v.etat_hote end;
    sa_maj timestamptz := case when suis_hote then v.maj_visiteur else v.maj_hote end;
begin
    select * into autre from prive.profils where id = case when suis_hote then v.visiteur else v.hote end;
    return jsonb_build_object(
        'id', v.id, 'role', case when suis_hote then 'hote' else 'visiteur' end,
        'etat', v.etat, 'raison', v.raison,
        'ami', prive.fiche(autre),
        'autre', case when son_etat is null then null
                      else son_etat || jsonb_build_object('age', round(extract(epoch from now() - sa_maj)::numeric, 1)) end);
end $$;

-- Un état propre : la position de 0 à 1, le sens (-1 ou 1), un mot d'animation. Rien d'autre ne passe.
create function prive.etat_propre(e jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare x numeric; sens int; anim text;
begin
    if e is null or jsonb_typeof(e) <> 'object' then raise exception 'etat_invalide'; end if;
    if jsonb_typeof(e->'x') is distinct from 'number' then raise exception 'etat_invalide'; end if;
    x := (e->>'x')::numeric;
    sens := coalesce((e->>'sens')::int, 1);
    anim := coalesce(e->>'anim', 'repos');
    if x < 0 or x > 1 or sens not in (-1, 1) or anim !~ '^[a-zA-Z0-9]{1,20}$' then raise exception 'etat_invalide'; end if;
    return jsonb_build_object('x', round(x, 4), 'sens', sens, 'anim', anim);
end $$;

-- ------------------------------------------------------------------ Demander, répondre, finir

create function public.demander_visite(ami uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    moi prive.profils;
    lui prive.profils;
    nouvelle uuid;
begin
    perform prive.exiger_ami(mon_id, ami);
    perform prive.nettoyer_visites();
    select * into moi from prive.profils where id = mon_id;
    select * into lui from prive.profils where id = ami;
    if moi.presence <> 'enLigne' or moi.fantome then raise exception 'pas_dispo'; end if;
    if prive.presence_vue(lui) <> 'enLigne' then raise exception 'ami_absent'; end if;
    if exists (select 1 from prive.visites where etat <> 'finie' and mon_id in (visiteur, hote)) then raise exception 'deja_en_visite'; end if;
    if exists (select 1 from prive.visites where etat <> 'finie' and ami in (visiteur, hote)) then raise exception 'ami_occupe'; end if;
    perform prive.limiter(mon_id, ami, 'visite', 10, interval '1 hour');
    insert into prive.visites (visiteur, hote) values (mon_id, ami) returning id into nouvelle;
    insert into prive.signaux (a, de, type, donnees) values (ami, mon_id, 'visite', jsonb_build_object('visite', nouvelle));
    return nouvelle;
end $$;

create function public.repondre_visite(visite uuid, accepter boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    v prive.visites;
begin
    perform prive.nettoyer_visites();
    select * into v from prive.visites where id = visite and hote = mon_id;
    if v.id is null then raise exception 'visite_inconnue'; end if;
    if v.etat <> 'demandee' then return prive.vue_visite(v, mon_id); end if;
    if accepter then
        update prive.visites set etat = 'en_cours', debut = now(), activite = now() where id = visite returning * into v;
    else
        update prive.visites set etat = 'finie', raison = 'refusee', fin = now() where id = visite returning * into v;
    end if;
    -- L'ami n'est pas prévenu d'un refus par un signal : il le voit en lisant sa visite.
    return prive.vue_visite(v, mon_id);
end $$;

create function public.terminer_visite(visite uuid) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare mon_id uuid := prive.moi();
begin
    update prive.visites set etat = 'finie', raison = 'rentre', fin = now()
        where id = visite and etat <> 'finie' and mon_id in (visiteur, hote);
end $$;

-- ------------------------------------------------------------------ Pendant la visite

-- Écrit l'état de sa créature (sauf si `etat` est nul : on ne fait que lire) et rend celui de l'ami.
-- Appelée 2 ou 3 fois par seconde par chacun, seulement pendant une visite.
create function public.etat_visite(visite uuid, etat jsonb default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    v prive.visites;
begin
    perform prive.nettoyer_visites();
    select * into v from prive.visites where id = visite and mon_id in (visiteur, hote);
    if v.id is null then raise exception 'visite_inconnue'; end if;
    if etat is not null and v.etat = 'en_cours' then
        if v.hote = mon_id then
            update prive.visites set etat_hote = prive.etat_propre(etat), maj_hote = now(), activite = now() where id = visite returning * into v;
        else
            update prive.visites set etat_visiteur = prive.etat_propre(etat), maj_visiteur = now(), activite = now() where id = visite returning * into v;
        end if;
    end if;
    return prive.vue_visite(v, mon_id);
end $$;

-- Au lancement : la visite en cours, s'il y en a une (elle survit à un redémarrage de l'app).
create function public.ma_visite() returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    v prive.visites;
begin
    perform prive.nettoyer_visites();
    select * into v from prive.visites where etat <> 'finie' and mon_id in (visiteur, hote) order by cree_le desc limit 1;
    if v.id is null then return null; end if;
    return prive.vue_visite(v, mon_id);
end $$;

-- ------------------------------------------------------------------ Droits

revoke execute on function public.demander_visite, public.repondre_visite, public.terminer_visite,
    public.etat_visite, public.ma_visite from public, anon;
revoke execute on function prive.nettoyer_visites, prive.vue_visite, prive.etat_propre from public, anon, authenticated;
grant execute on function public.demander_visite, public.repondre_visite, public.terminer_visite,
    public.etat_visite, public.ma_visite to authenticated;
