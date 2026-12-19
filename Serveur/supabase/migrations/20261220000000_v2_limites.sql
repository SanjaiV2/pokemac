-- Deux limites qui manquaient à la V2.

-- Les mauvais codes d'ami comptent aussi dans les 20 essais par heure : on ne devine pas un code en les essayant tous.
create or replace function public.demander_ami(code text) returns text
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
    then return 'code_inconnu'; end if;          -- pas une erreur : elle effacerait aussi l'essai qu'on vient de compter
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

-- Au plus 50 mots à la fois, les plus anciens d'abord : les suivants arrivent quand ceux-là sont lus.
create or replace function public.battement(presence text, recus bigint[] default '{}', messages_recus uuid[] default '{}') returns jsonb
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
                              from (select * from prive.messages where a = mon_id and lu_le is null order by envoye_le limit 50) m
                              join prive.profils p on p.id = m.de), '[]'),
        'signaux', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'type', s.type, 'de', prive.fiche(p), 'donnees', s.donnees) order by s.id)
                             from prive.signaux s join prive.profils p on p.id = s.de where s.a = mon_id), '[]'));
end $$;
