-- PokéMac V2 : comptes, amis, présence, mots, toc-toc, voyages.
--
-- Les tables sont dans le schéma `prive`, que l'API n'expose pas : l'app ne passe QUE par les
-- fonctions de `public`, qui vérifient à chaque fois qui parle (auth.uid()) et l'amitié.
-- Les erreurs sont des mots-clés (« code_inconnu ») : l'app les traduit en phrases.

create schema if not exists prive;
revoke all on schema prive from public, anon, authenticated;

-- ------------------------------------------------------------------ Tables

create table prive.profils (
    id          uuid primary key default gen_random_uuid(),
    compte      uuid not null unique references auth.users (id) on delete cascade,
    code        text not null unique,                 -- PEP-4K7
    pseudo      text not null,
    creature    jsonb not null,                       -- nom, espèce, couleur, stade, objets portés
    sauvegarde  jsonb,                                -- pour retrouver sa créature sur un autre Mac
    statut      text,
    fantome     boolean not null default false,
    presence    text not null default 'horsLigne',
    vu_le       timestamptz not null default now(),   -- interne
    vu_public   timestamptz,                          -- ce que voient les amis (figé en mode fantôme)
    secours     text unique,                          -- empreinte du code de secours, jamais le code
    cree_le     timestamptz not null default now()
);

create table prive.amities (
    demandeur    uuid not null references prive.profils (id) on delete cascade,
    destinataire uuid not null references prive.profils (id) on delete cascade,
    acceptee     boolean not null default false,
    cree_le      timestamptz not null default now(),
    primary key (demandeur, destinataire),
    check (demandeur <> destinataire)
);
create unique index amities_paire on prive.amities (least(demandeur, destinataire), greatest(demandeur, destinataire));
create index amities_destinataire on prive.amities (destinataire);

create table prive.blocages (
    bloqueur uuid not null references prive.profils (id) on delete cascade,
    bloque   uuid not null references prive.profils (id) on delete cascade,
    primary key (bloqueur, bloque)
);

create table prive.invitations (
    jeton     text primary key,
    auteur    uuid not null references prive.profils (id) on delete cascade,
    expire_le timestamptz not null default now() + interval '7 days'
);

create table prive.messages (
    id        uuid primary key,                       -- choisi par l'app : un renvoi ne crée pas de doublon
    de        uuid not null references prive.profils (id) on delete cascade,
    a         uuid not null references prive.profils (id) on delete cascade,
    texte     text not null,
    papier    text not null,
    emoji     text,
    envoye_le timestamptz not null default now(),
    livre_le  timestamptz,
    lu_le     timestamptz
);
create index messages_a on prive.messages (a) where lu_le is null;
create index messages_lus on prive.messages (lu_le) where lu_le is not null;
create index messages_age on prive.messages (envoye_le);

-- Les petites nouvelles à apporter une fois : livré, lu, réaction, toc-toc, nouvel ami, stade.
create table prive.signaux (
    id      bigint generated always as identity primary key,
    a       uuid not null references prive.profils (id) on delete cascade,
    de      uuid not null references prive.profils (id) on delete cascade,
    type    text not null,
    donnees jsonb not null default '{}',
    cree_le timestamptz not null default now()
);
create index signaux_a on prive.signaux (a);
create index signaux_age on prive.signaux (cree_le);

-- Pour les limites (30 mots par heure et par ami, 1 toc-toc toutes les 5 minutes…).
create table prive.envois (
    de    uuid not null references prive.profils (id) on delete cascade,
    a     uuid,
    genre text not null,
    quand timestamptz not null default now()
);
create index envois_de on prive.envois (de, genre, quand);
create index envois_age on prive.envois (quand);

create table prive.signalements (
    id      bigint generated always as identity primary key,
    par     uuid references prive.profils (id) on delete set null,
    vise    uuid references prive.profils (id) on delete set null,
    texte   text not null,
    cree_le timestamptz not null default now()
);

create table prive.voyages (
    profil uuid not null references prive.profils (id) on delete cascade,
    debut  timestamptz not null,
    fin    timestamptz not null default now()
);
create index voyages_profil on prive.voyages (profil, fin);

-- Deux créatures se sont croisées : la seconde à rentrer voit la même rencontre que la première.
create table prive.rencontres (
    pour  uuid not null references prive.profils (id) on delete cascade,
    ami   uuid not null references prive.profils (id) on delete cascade,
    quand timestamptz not null default now(),
    primary key (pour, ami)
);

-- Ceinture et bretelles : même exposées par erreur, les tables ne montrent rien.
do $$
declare t text;
begin
    for t in select tablename from pg_tables where schemaname = 'prive' loop
        execute format('alter table prive.%I enable row level security', t);
    end loop;
end $$;

-- ------------------------------------------------------------------ Outils internes

create function prive.moi() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare mon_id uuid;
begin
    select id into mon_id from prive.profils where compte = auth.uid();
    if mon_id is null then raise exception 'sans_profil'; end if;
    return mon_id;
end $$;

create function prive.amis_de(qui uuid) returns setof uuid
language sql stable security definer set search_path = '' as $$
    select case when demandeur = qui then destinataire else demandeur end
    from prive.amities where acceptee and qui in (demandeur, destinataire)
$$;

create function prive.exiger_ami(qui uuid, ami uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
    if ami is null or ami not in (select prive.amis_de(qui)) then raise exception 'pas_ami'; end if;
end $$;

-- Ce que les amis voient : hors ligne sans signal depuis 45 s, ou en mode fantôme.
create function prive.presence_vue(p prive.profils) returns text
language sql stable set search_path = '' as $$
    select case when p.fantome or p.vu_le < now() - interval '45 seconds' then 'horsLigne' else p.presence end
$$;

create function prive.fiche(p prive.profils) returns jsonb
language sql stable set search_path = '' as $$
    select jsonb_build_object(
        'id', p.id, 'pseudo', p.pseudo, 'creature', p.creature, 'statut', p.statut,
        'presence', prive.presence_vue(p), 'vu_le', floor(extract(epoch from p.vu_public)))
$$;

-- Ne garde que les champs prévus, avec des valeurs connues.
create function prive.creature_propre(c jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $$
declare objets jsonb;
begin
    if coalesce(btrim(c->>'nom'), '') = '' or char_length(c->>'nom') > 20
       or coalesce(c->>'espece', '') not in ('codeur','reveur','gamer','lecteur','bavard','toucheATout')
       or coalesce(c->>'teinte', '') not in ('rouge','orange','jaune','vert','bleu','violet','rose','gris')
       or coalesce(c->>'stade', '') not in ('bebe','jeune','adulte','ancienne')
    then raise exception 'creature_invalide'; end if;
    select coalesce(jsonb_agg(o), '[]') into objets from (
        select o from jsonb_array_elements_text(
            case when jsonb_typeof(c->'objets') = 'array' then c->'objets' else '[]' end) o
        where o ~ '^[a-zA-Z]{1,30}$' limit 3) s;
    return jsonb_build_object('nom', btrim(c->>'nom'), 'espece', c->>'espece', 'teinte', c->>'teinte',
        'brillante', coalesce((c->>'brillante')::boolean, false), 'stade', c->>'stade', 'objets', objets);
end $$;

create function prive.pseudo_propre(p text) returns text
language plpgsql immutable set search_path = '' as $$
begin
    p := btrim(regexp_replace(coalesce(p, ''), '[[:cntrl:]]', '', 'g'));
    if char_length(p) not between 1 and 20 then raise exception 'pseudo_invalide'; end if;
    return p;
end $$;

-- Trois lettres, un tiret, trois signes ; sans O/0, I/1 ni L, qui se confondent.
create function prive.nouveau_code() returns text
language plpgsql volatile set search_path = '' as $$
declare
    lettres constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ';
    signes  constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    c text;
begin
    loop
        c := '';
        for i in 1..3 loop c := c || substr(lettres, 1 + floor(random() * length(lettres))::int, 1); end loop;
        c := c || '-';
        for i in 1..3 loop c := c || substr(signes, 1 + floor(random() * length(signes))::int, 1); end loop;
        exit when not exists (select 1 from prive.profils where code = c);
    end loop;
    return c;
end $$;

create function prive.limiter(qui uuid, vers uuid, le_genre text, maximum int, duree interval) returns void
language plpgsql security definer set search_path = '' as $$
begin
    -- Deux appels en même temps ne passent pas tous les deux sous la limite.
    perform pg_advisory_xact_lock(hashtextextended(qui::text || coalesce(vers::text, '') || le_genre, 0));
    if (select count(*) from prive.envois
        where de = qui and genre = le_genre and a is not distinct from vers and quand > now() - duree) >= maximum
    then raise exception 'trop_vite'; end if;
    insert into prive.envois (de, a, genre) values (qui, vers, le_genre);
end $$;

create function prive.lier(un uuid, autre uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
    if (select count(*) from prive.amis_de(un)) >= 50 or (select count(*) from prive.amis_de(autre)) >= 50
    then raise exception 'trop_amis'; end if;
    update prive.amities set acceptee = true
        where (demandeur, destinataire) in ((un, autre), (autre, un));
    if not found then insert into prive.amities (demandeur, destinataire, acceptee) values (un, autre, true); end if;
    insert into prive.signaux (a, de, type) values (autre, un, 'ami');
end $$;

-- Effacement automatique, sans tâche planifiée : chaque signal de vie fait un peu de ménage.
create function prive.menage() returns void
language sql security definer set search_path = '' as $$
    delete from prive.messages where lu_le < now() - interval '10 minutes' or envoye_le < now() - interval '30 days';
    delete from prive.signaux where cree_le < now() - interval '30 days'
        or (type = 'toctoc' and cree_le < now() - interval '2 minutes');
    delete from prive.envois where quand < now() - interval '1 hour';
    delete from prive.invitations where expire_le < now();
    delete from prive.voyages where fin < now() - interval '3 days';
    delete from prive.rencontres where quand < now() - interval '3 days';
$$;

-- ------------------------------------------------------------------ Compte

create function public.creer_profil(pseudo text, creature jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare p prive.profils;
begin
    if auth.uid() is null then raise exception 'non_connecte'; end if;
    insert into prive.profils (compte, code, pseudo, creature)
        values (auth.uid(), prive.nouveau_code(), prive.pseudo_propre(pseudo), prive.creature_propre(creature))
        on conflict (compte) do nothing;
    select * into p from prive.profils where compte = auth.uid();
    return jsonb_build_object('id', p.id, 'code', p.code, 'pseudo', p.pseudo);
end $$;

-- Envoie tout le profil visible d'un coup ; prévient les amis quand elle passe un stade.
create function public.maj_profil(pseudo text, creature jsonb, statut text, fantome boolean, sauvegarde jsonb default null)
returns void language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    avant text;
    propre jsonb := prive.creature_propre(creature);
begin
    if char_length(statut) > 40 then raise exception 'statut_trop_long'; end if;
    if pg_column_size(sauvegarde) > 4000 then raise exception 'sauvegarde_trop_grosse'; end if;
    select p.creature->>'stade' into avant from prive.profils p where p.id = mon_id for update;
    update prive.profils p set pseudo = prive.pseudo_propre(maj_profil.pseudo), creature = propre,
        statut = nullif(btrim(maj_profil.statut), ''), fantome = coalesce(maj_profil.fantome, false),
        sauvegarde = coalesce(maj_profil.sauvegarde, p.sauvegarde)
        where p.id = mon_id;
    if array_position(array['bebe','jeune','adulte','ancienne'], propre->>'stade')
       > array_position(array['bebe','jeune','adulte','ancienne'], avant) then
        insert into prive.signaux (a, de, type, donnees)
            select ami, mon_id, 'stade', jsonb_build_object('stade', propre->>'stade') from prive.amis_de(mon_id) ami;
    end if;
end $$;

-- Le code n'est montré qu'une fois ; le serveur n'en garde que l'empreinte.
create function public.creer_code_secours() returns text
language plpgsql security definer set search_path = '' as $$
declare
    mon_id uuid := prive.moi();
    brut text := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12)
                    || substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
begin
    update prive.profils set secours = encode(sha256(convert_to(brut, 'UTF8')), 'hex') where id = mon_id;
    return concat_ws('-', substr(brut, 1, 5), substr(brut, 6, 5), substr(brut, 11, 5), substr(brut, 16, 5));
end $$;

-- Sur le nouveau Mac : le profil change de compte. Le code ne sert qu'une fois.
create function public.recuperer(code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    p prive.profils;
    ancien uuid;
    empreinte text := encode(sha256(convert_to(upper(regexp_replace(coalesce(code, ''), '[^0-9A-Za-z]', '', 'g')), 'UTF8')), 'hex');
begin
    if auth.uid() is null then raise exception 'non_connecte'; end if;
    if exists (select 1 from prive.profils where compte = auth.uid()) then raise exception 'deja_un_compte'; end if;
    select * into p from prive.profils where secours = empreinte for update;
    if p.id is null then raise exception 'code_inconnu'; end if;
    ancien := p.compte;
    update prive.profils set compte = auth.uid(), secours = null where id = p.id;
    delete from auth.users where id = ancien;
    return jsonb_build_object('id', p.id, 'code', p.code, 'pseudo', p.pseudo, 'creature', p.creature,
                              'sauvegarde', p.sauvegarde, 'statut', p.statut);
end $$;

create function public.supprimer_compte() returns void
language plpgsql security definer set search_path = '' as $$
begin
    delete from prive.profils where compte = auth.uid();
    delete from auth.users where id = auth.uid();
end $$;

-- ------------------------------------------------------------------ Amis

create function public.demander_ami(code text) returns text
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    vise uuid;
    propre text := upper(regexp_replace(coalesce(code, ''), '[^0-9A-Za-z]', '', 'g'));
    lien prive.amities;
begin
    perform prive.limiter(mon_id, null, 'demande', 20, interval '1 hour');
    select p.id into vise from prive.profils p where p.code = substr(propre, 1, 3) || '-' || substr(propre, 4);
    if vise is null or exists (select 1 from prive.blocages where bloqueur = vise and bloque = mon_id)
    then raise exception 'code_inconnu'; end if;
    if vise = mon_id then raise exception 'cest_toi'; end if;
    select * into lien from prive.amities where (demandeur, destinataire) in ((mon_id, vise), (vise, mon_id));
    if lien.acceptee then raise exception 'deja_ami'; end if;
    delete from prive.blocages where bloqueur = mon_id and bloque = vise;
    if lien.demandeur = vise then
        perform prive.lier(mon_id, vise);          -- chacun a demandé l'autre
        return 'ami';
    end if;
    if lien.demandeur is null then
        if (select count(*) from prive.amis_de(mon_id)) >= 50 then raise exception 'trop_amis'; end if;
        insert into prive.amities (demandeur, destinataire) values (mon_id, vise) on conflict do nothing;
    end if;
    return 'demande';
end $$;

create function public.repondre_demande(ami uuid, accepter boolean) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare mon_id uuid := prive.moi();
begin
    if not exists (select 1 from prive.amities where demandeur = ami and destinataire = mon_id and not acceptee)
    then raise exception 'demande_inconnue'; end if;
    if accepter then perform prive.lier(mon_id, ami);
    else delete from prive.amities where demandeur = ami and destinataire = mon_id; end if;
end $$;

create function public.creer_invitation() returns text
language plpgsql security definer set search_path = '' as $$
declare
    mon_id uuid := prive.moi();
    le_jeton text := replace(gen_random_uuid()::text, '-', '');
begin
    perform prive.limiter(mon_id, null, 'invitation', 10, interval '1 hour');
    insert into prive.invitations (jeton, auteur) values (le_jeton, mon_id);
    return le_jeton;
end $$;

-- Créer le lien vaut accord : l'ami est ajouté directement. Un lien peut servir à plusieurs amis pendant 7 jours.
create function public.accepter_invitation(jeton text) returns text
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    hote uuid;
begin
    select i.auteur into hote from prive.invitations i where i.jeton = jeton and i.expire_le > now();
    if hote is null or exists (select 1 from prive.blocages where bloqueur = hote and bloque = mon_id)
    then raise exception 'invitation_invalide'; end if;
    if hote = mon_id then raise exception 'cest_toi'; end if;
    if hote in (select prive.amis_de(mon_id)) then raise exception 'deja_ami'; end if;
    delete from prive.blocages where bloqueur = mon_id and bloque = hote;
    perform prive.lier(mon_id, hote);
    return (select p.pseudo from prive.profils p where p.id = hote);
end $$;

create function public.retirer_ami(ami uuid, bloquer boolean default false) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare mon_id uuid := prive.moi();
begin
    delete from prive.amities where (demandeur, destinataire) in ((mon_id, ami), (ami, mon_id));
    delete from prive.signaux where (a, de) in ((mon_id, ami), (ami, mon_id));
    delete from prive.messages where (a, de) in ((mon_id, ami), (ami, mon_id));
    if bloquer then insert into prive.blocages (bloqueur, bloque) values (mon_id, ami) on conflict do nothing; end if;
end $$;

-- ------------------------------------------------------------------ Mots, réactions, toc-toc

create function public.envoyer_message(id uuid, a uuid, texte text, papier text, emoji text default null) returns text
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    p prive.profils;
begin
    perform prive.exiger_ami(mon_id, a);
    if char_length(texte) > 280 or char_length(coalesce(emoji, '')) > 8
       or (btrim(coalesce(texte, '')) = '' and coalesce(emoji, '') = '') then raise exception 'mot_invalide'; end if;
    if papier not in ('lettre','postIt','cartePostale','avion','bouteille') then raise exception 'mot_invalide'; end if;
    if not exists (select 1 from prive.messages m where m.id = id) then
        perform prive.limiter(mon_id, a, 'mot', 30, interval '1 hour');
        insert into prive.messages (id, de, a, texte, papier, emoji)
            values (id, mon_id, a, btrim(coalesce(texte, '')), papier, nullif(emoji, ''));
    end if;
    select * into p from prive.profils where profils.id = a;
    return case when prive.presence_vue(p) in ('enLigne', 'absent') then 'direct' else 'boite' end;
end $$;

-- Ouvert : l'expéditeur le sait, et le texte quitte le serveur 10 minutes après (le temps de pouvoir signaler).
create function public.lire_message(id uuid) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    auteur uuid;
begin
    update prive.messages m set lu_le = now(), livre_le = coalesce(m.livre_le, now())
        where m.id = id and m.a = mon_id and m.lu_le is null returning m.de into auteur;
    if auteur is not null then
        insert into prive.signaux (a, de, type, donnees) values (auteur, mon_id, 'lu', jsonb_build_object('message', id));
    end if;
end $$;

create function public.reagir(ami uuid, message uuid, reaction text) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare mon_id uuid := prive.moi();
begin
    perform prive.exiger_ami(mon_id, ami);
    if reaction not in ('coeur','rire','wow','triste','pouce') then raise exception 'mot_invalide'; end if;
    perform prive.limiter(mon_id, ami, 'reaction', 60, interval '1 hour');
    insert into prive.signaux (a, de, type, donnees)
        values (ami, mon_id, 'reaction', jsonb_build_object('message', message, 'reaction', reaction));
end $$;

create function public.signaler(message uuid) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare mon_id uuid := prive.moi();
begin
    insert into prive.signalements (par, vise, texte)
        select mon_id, m.de, m.texte from prive.messages m where m.id = message and m.a = mon_id;
    if not found then raise exception 'message_efface'; end if;
end $$;

create function public.toc_toc(ami uuid) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    p prive.profils;
begin
    perform prive.exiger_ami(mon_id, ami);
    select * into p from prive.profils where id = ami;
    if prive.presence_vue(p) not in ('enLigne', 'absent') then raise exception 'ami_absent'; end if;
    perform prive.limiter(mon_id, ami, 'toctoc', 1, interval '5 minutes');
    insert into prive.signaux (a, de, type) values (ami, mon_id, 'toctoc');
end $$;

-- ------------------------------------------------------------------ Signal de vie

-- Toutes les 5 à 15 secondes : « je suis là », ce que j'ai bien reçu, et tout ce qui m'attend.
-- Rien n'est effacé avant que l'app confirme la réception : une réponse perdue revient au tour suivant.
create function public.battement(presence text, recus bigint[] default '{}', messages_recus uuid[] default '{}') returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    je_suis prive.profils;
begin
    if presence not in ('enLigne', 'absent', 'nePasDeranger', 'horsLigne') then raise exception 'presence_invalide'; end if;
    update prive.profils p set presence = battement.presence, vu_le = now(),
        vu_public = case when p.fantome then p.vu_public else now() end
        where p.id = mon_id returning * into je_suis;
    delete from prive.signaux s where s.a = mon_id and s.id = any (recus);
    with livres as (
        update prive.messages m set livre_le = now()
            where m.a = mon_id and m.id = any (messages_recus) and m.livre_le is null returning m.id, m.de)
    insert into prive.signaux (a, de, type, donnees)
        select l.de, mon_id, 'livre', jsonb_build_object('message', l.id) from livres l where not je_suis.fantome;
    perform prive.menage();
    return jsonb_build_object(
        'moi', jsonb_build_object('id', je_suis.id, 'code', je_suis.code, 'pseudo', je_suis.pseudo,
                                  'statut', je_suis.statut, 'fantome', je_suis.fantome, 'secours', je_suis.secours is not null),
        'amis', coalesce((select jsonb_agg(prive.fiche(p) order by lower(p.pseudo), p.id)
                          from prive.profils p where p.id in (select prive.amis_de(mon_id))), '[]'),
        'demandes', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'pseudo', p.pseudo, 'creature', p.creature) order by d.cree_le)
                              from prive.amities d join prive.profils p on p.id = d.demandeur
                              where d.destinataire = mon_id and not d.acceptee), '[]'),
        'messages', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'de', prive.fiche(p), 'texte', m.texte,
                                  'papier', m.papier, 'emoji', m.emoji, 'envoye_le', floor(extract(epoch from m.envoye_le))) order by m.envoye_le)
                              from prive.messages m join prive.profils p on p.id = m.de
                              where m.a = mon_id and m.lu_le is null), '[]'),
        'signaux', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'type', s.type, 'de', prive.fiche(p), 'donnees', s.donnees) order by s.id)
                             from prive.signaux s join prive.profils p on p.id = s.de where s.a = mon_id), '[]'));
end $$;

-- ------------------------------------------------------------------ Voyages

-- De retour d'un voyage : a-t-elle croisé la créature d'un ami absent au même moment ? (nil le plus souvent)
create function public.retour_voyage(debut timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
    mon_id uuid := prive.moi();
    croise uuid;
    ensemble constant interval := interval '2 hours';
begin
    if debut is null or debut > now() - interval '7 hours' then return null; end if;
    debut := greatest(debut, now() - interval '3 days');
    insert into prive.voyages (profil, debut) values (mon_id, debut);
    delete from prive.rencontres r where r.pour = mon_id and r.quand > debut returning r.ami into croise;
    if croise is null and random() < 0.35 then
        select p.id into croise from prive.profils p
            where p.id in (select prive.amis_de(mon_id)) and not p.fantome
              and (p.vu_le < now() - ensemble
                   or exists (select 1 from prive.voyages v where v.profil = p.id
                              and least(v.fin, now()) - greatest(v.debut, debut) >= ensemble))
            order by random() limit 1;
        if croise is not null then
            insert into prive.rencontres (pour, ami) values (croise, mon_id)
                on conflict (pour, ami) do update set quand = now();
        end if;
    end if;
    return (select p.creature from prive.profils p where p.id = croise);
end $$;

-- ------------------------------------------------------------------ Droits

-- L'app ne peut appeler que les fonctions de `public`, une fois connectée (compte anonyme).
revoke execute on all functions in schema public from public, anon;
revoke execute on all functions in schema prive from public, anon, authenticated;
grant execute on function
    public.creer_profil, public.maj_profil, public.creer_code_secours, public.recuperer, public.supprimer_compte,
    public.demander_ami, public.repondre_demande, public.creer_invitation, public.accepter_invitation, public.retirer_ami,
    public.envoyer_message, public.lire_message, public.reagir, public.signaler, public.toc_toc,
    public.battement, public.retour_voyage
to authenticated;
