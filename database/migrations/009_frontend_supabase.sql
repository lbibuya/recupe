begin;

drop trigger if exists trg_historiser_changement_statut on public.expeditions;
drop trigger if exists trg_historiser_statut on public.expeditions;
drop function if exists public.attribuer_expedition(uuid, uuid, uuid, text);
drop function if exists public.changer_statut_expedition(uuid, text, uuid, text);

drop policy if exists preuves_storage_select_owner on storage.objects;
create policy preuves_storage_select_owner
on storage.objects for select to authenticated
using (
  bucket_id = 'preuves-livraison'
  and (
    public.app_is_admin()
    or (storage.foldername(name))[1] = public.app_livreur_id()::text
    or exists (
      select 1
      from public.preuves_livraison proof
      where proof.storage_bucket = storage.objects.bucket_id
        and proof.storage_path = storage.objects.name
    )
  )
);

drop policy if exists clients_select_related on public.clients;
create policy clients_select_related on public.clients for select to authenticated
using (
  exists (
    select 1
    from public.expeditions e
    where clients.id in (e.sender_id, e.receiver_id)
      and (
        e.sender_id = public.app_client_id()
        or e.receiver_id = public.app_client_id()
        or (
          e.delivery_person_id = public.app_livreur_id()
          and exists (
            select 1 from public.attributions a
            where a.expedition_id = e.id
              and a.livreur_id = public.app_livreur_id()
              and a.active
          )
        )
      )
  )
);

drop policy if exists livreurs_select_related on public.livreurs;
create policy livreurs_select_related on public.livreurs for select to authenticated
using (
  exists (
    select 1
    from public.expeditions e
    where e.delivery_person_id = livreurs.id
      and (
        e.sender_id = public.app_client_id()
        or e.receiver_id = public.app_client_id()
        or (
          e.delivery_person_id = public.app_livreur_id()
          and exists (
            select 1 from public.attributions a
            where a.expedition_id = e.id
              and a.livreur_id = public.app_livreur_id()
              and a.active
          )
        )
      )
  )
);

drop policy if exists profiles_select_related on public.profiles;
create policy profiles_select_related on public.profiles for select to authenticated
using (
  exists (
    select 1
    from public.expeditions e
    left join public.clients sender on sender.id = e.sender_id
    left join public.clients receiver on receiver.id = e.receiver_id
    left join public.livreurs courier on courier.id = e.delivery_person_id
    where profiles.id in (sender.profile_id, receiver.profile_id, courier.profile_id)
      and (
        e.sender_id = public.app_client_id()
        or e.receiver_id = public.app_client_id()
        or (
          e.delivery_person_id = public.app_livreur_id()
          and exists (
            select 1 from public.attributions a
            where a.expedition_id = e.id
              and a.livreur_id = public.app_livreur_id()
              and a.active
          )
        )
      )
  )
);

create or replace function public.app_insert_address(
  p_profile_id uuid,
  p_payload jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid;
begin
  insert into public.adresses (
    profile_id, libelle, ligne1, ligne2, ville, region, code_postal, pays,
    latitude, longitude, province, commune, quartier, avenue,
    numero_parcelle, telephone, instructions
  )
  values (
    p_profile_id,
    nullif(p_payload->>'libelle', ''),
    p_payload->>'ligne1',
    nullif(p_payload->>'ligne2', ''),
    p_payload->>'ville',
    nullif(p_payload->>'region', ''),
    nullif(p_payload->>'code_postal', ''),
    p_payload->>'pays',
    nullif(p_payload->>'latitude', '')::numeric,
    nullif(p_payload->>'longitude', '')::numeric,
    nullif(p_payload->>'province', ''),
    nullif(p_payload->>'commune', ''),
    nullif(p_payload->>'quartier', ''),
    nullif(p_payload->>'avenue', ''),
    nullif(p_payload->>'numero_parcelle', ''),
    nullif(p_payload->>'telephone', ''),
    nullif(p_payload->>'instructions', '')
  )
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.attribuer_expedition(
  p_expedition_id uuid,
  p_livreur_id uuid,
  p_motif text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
  v_old_status uuid;
  v_status uuid;
  v_attribution uuid;
begin
  if not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;

  select e.statut_id into v_old_status
  from public.expeditions e
  where e.id = p_expedition_id
    and e.paiement_statut = 'paiement_confirme'
    and e.amount_paid >= e.delivery_fee
  for update;
  if not found then
    raise exception 'EXPEDITION_INTROUVABLE_OU_PAIEMENT_INCOMPLET';
  end if;

  if exists (
    select 1
    from public.expeditions e
    join public.statuts s on s.id = e.statut_id
    where e.id = p_expedition_id
      and s.code in ('livre', 'arrivee_destination', 'terminee',
                     'echec_livraison', 'retourne', 'annulee')
  ) then
    raise exception 'EXPEDITION_NON_REATTRIBUABLE';
  end if;

  if not exists (
    select 1
    from public.livreurs l
    join public.profiles p on p.id = l.profile_id
    where l.id = p_livreur_id and l.disponible and p.actif
      and p.role = 'livreur'
  ) then
    raise exception 'LIVREUR_INTROUVABLE';
  end if;

  select id into v_status
  from public.statuts
  where code = 'en_attente_prise_en_charge' and actif
  limit 1;
  if v_status is null then
    raise exception 'STATUT_PRISE_EN_CHARGE_INTROUVABLE';
  end if;

  update public.attributions
  set active = false,
      date_fin = now(),
      motif_reattribution = coalesce(p_motif, motif_reattribution)
  where expedition_id = p_expedition_id and active;

  insert into public.attributions (
    expedition_id, livreur_id, attribuee_par, active, motif_reattribution
  )
  values (p_expedition_id, p_livreur_id, v_actor, true, p_motif)
  returning id into v_attribution;

  update public.expeditions
  set delivery_person_id = p_livreur_id,
      statut_id = v_status
  where id = p_expedition_id;

  insert into public.historiques_suivi (
    expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
  )
  values (
    p_expedition_id, v_old_status, v_status, v_actor,
    coalesce(p_motif, 'Livreur attribué')
  );

  insert into public.notifications (profile_id, titre, message, type, data)
  select l.profile_id, 'Nouvelle mission',
         'Une livraison vous a été attribuée',
         'attribution', jsonb_build_object('expedition_id', p_expedition_id)
  from public.livreurs l
  where l.id = p_livreur_id;

  return v_attribution;
end;
$$;

create or replace function public.creer_expedition(p_payload jsonb)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
  v_sender public.clients%rowtype;
  v_receiver public.clients%rowtype;
  v_courier public.livreurs%rowtype;
  v_pickup_id uuid;
  v_destination_id uuid;
  v_expedition_id uuid;
  v_tracking text;
  v_receipt text;
  v_status_id uuid;
  v_fee numeric(12,2);
  v_amount numeric(12,2);
  v_confirmed boolean;
  v_paid numeric(12,2);
  v_payment_status text;
begin
  if not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;

  v_fee := (p_payload->>'delivery_fee')::numeric;
  v_amount := coalesce((p_payload->>'amount_paid')::numeric, 0);
  v_confirmed := coalesce((p_payload->>'payment_confirmed')::boolean, false);
  if v_fee < 0 or v_amount < 0 or v_amount > v_fee then
    raise exception 'MONTANT_INVALIDE';
  end if;
  if v_confirmed and v_amount = 0 and v_fee > 0 then
    raise exception 'PAIEMENT_CONFIRME_SANS_MONTANT';
  end if;

  select c.* into v_sender
  from public.clients c
  join public.profiles p on p.id = c.profile_id
  where c.id = (p_payload->>'sender_id')::uuid
    and p.role = 'client' and p.actif;
  if not found then
    raise exception 'EXPEDITEUR_INTROUVABLE';
  end if;

  select c.* into v_receiver
  from public.clients c
  join public.profiles p on p.id = c.profile_id
  where c.id = (p_payload->>'receiver_id')::uuid
    and p.role = 'client' and p.actif;
  if not found then
    raise exception 'DESTINATAIRE_INTROUVABLE';
  end if;

  select l.* into v_courier
  from public.livreurs l
  join public.profiles p on p.id = l.profile_id
  where l.id = (p_payload->>'delivery_person_id')::uuid
    and l.disponible and p.actif and p.role = 'livreur';
  if not found then
    raise exception 'LIVREUR_INTROUVABLE';
  end if;

  v_payment_status := case
    when v_confirmed and v_amount >= v_fee then 'paiement_confirme'
    when v_confirmed and v_amount > 0 then 'paiement_partiel'
    else 'en_attente_paiement'
  end;
  v_paid := case when v_confirmed then v_amount else 0 end;
  select id into v_status_id
  from public.statuts
  where code = case
    when v_payment_status = 'paiement_confirme'
      then 'en_attente_prise_en_charge'
    else 'en_attente_paiement'
  end and actif
  limit 1;
  if v_status_id is null then
    raise exception 'STATUT_INITIAL_INTROUVABLE';
  end if;

  v_pickup_id := public.app_insert_address(
    v_sender.profile_id, p_payload->'adresse_expedition'
  );
  v_destination_id := public.app_insert_address(
    v_receiver.profile_id, p_payload->'adresse_destination'
  );
  v_tracking := 'EXP-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 24));
  if v_confirmed then
    v_receipt := 'REC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 16));
  end if;

  insert into public.expeditions (
    numero_suivi, sender_id, receiver_id, delivery_person_id,
    adresse_expedition_id, adresse_destination_id, statut_id,
    description_contenu, poids_kg, notes, type_colis, dimensions,
    valeur_declaree, delivery_fee, amount_paid, paiement_statut,
    paiement_confirme_le, paiement_confirme_par
  )
  values (
    v_tracking, v_sender.id, v_receiver.id, v_courier.id,
    v_pickup_id, v_destination_id, v_status_id,
    nullif(p_payload->>'description_contenu', ''),
    nullif(p_payload->>'poids_kg', '')::numeric,
    nullif(p_payload->>'notes', ''),
    nullif(p_payload->>'type_colis', ''),
    p_payload->'dimensions',
    nullif(p_payload->>'valeur_declaree', '')::numeric,
    v_fee, v_paid, v_payment_status,
    case when v_confirmed
      then coalesce(nullif(p_payload->>'payment_date', '')::timestamptz, now())
      else null end,
    case when v_confirmed then v_actor else null end
  )
  returning id into v_expedition_id;

  insert into public.historiques_suivi (
    expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
  )
  values (
    v_expedition_id, null, v_status_id, v_actor,
    'Expédition créée par l’administration'
  );

  if v_amount > 0 or v_confirmed then
    insert into public.paiements (
      expedition_id, montant, mode, reference, date_paiement,
      confirme, confirme_par, numero_recu
    )
    values (
      v_expedition_id, v_amount,
      coalesce(nullif(p_payload->>'payment_mode', ''), 'autre'),
      nullif(p_payload->>'payment_reference', ''),
      coalesce(nullif(p_payload->>'payment_date', '')::timestamptz, now()),
      v_confirmed,
      case when v_confirmed then v_actor else null end,
      v_receipt
    );
  end if;

  if v_payment_status = 'paiement_confirme' then
    perform public.attribuer_expedition(
      v_expedition_id, v_courier.id, 'Attribution à la création'
    );
  end if;

  insert into public.notifications (profile_id, titre, message, type, data)
  select distinct c.profile_id, 'Nouvelle expédition',
         case when v_payment_status = 'paiement_confirme'
           then 'Le colis ' || v_tracking || ' est créé et le paiement est confirmé.'
           else 'Le colis ' || v_tracking || ' est créé; le paiement intégral reste à confirmer.'
         end,
         'nouvelle_expedition', jsonb_build_object('expedition_id', v_expedition_id)
  from public.clients c
  where c.id in (v_sender.id, v_receiver.id);

  return v_expedition_id;
end;
$$;

create or replace function public.modifier_expedition(
  p_expedition_id uuid,
  p_payload jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
  v_shipment public.expeditions%rowtype;
  v_sender_profile uuid;
  v_receiver_profile uuid;
begin
  if not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;

  select e.* into v_shipment
  from public.expeditions e
  join public.clients sender on sender.id = e.sender_id
  left join public.clients receiver on receiver.id = e.receiver_id
  where e.id = p_expedition_id
  for update of e;
  if not found then
    raise exception 'EXPEDITION_INTROUVABLE';
  end if;
  select profile_id into v_sender_profile
  from public.clients where id = v_shipment.sender_id;
  select profile_id into v_receiver_profile
  from public.clients where id = v_shipment.receiver_id;

  if p_payload ? 'adresse_expedition' then
    update public.expeditions
    set adresse_expedition_id =
      public.app_insert_address(v_sender_profile, p_payload->'adresse_expedition')
    where id = p_expedition_id;
  end if;
  if p_payload ? 'adresse_destination' then
    if v_receiver_profile is null then
      raise exception 'DESTINATAIRE_INTROUVABLE';
    end if;
    update public.expeditions
    set adresse_destination_id =
      public.app_insert_address(v_receiver_profile, p_payload->'adresse_destination')
    where id = p_expedition_id;
  end if;

  update public.expeditions
  set description_contenu = case when p_payload ? 'description_contenu'
        then nullif(p_payload->>'description_contenu', '')
        else description_contenu end,
      poids_kg = case when p_payload ? 'poids_kg'
        then nullif(p_payload->>'poids_kg', '')::numeric
        else poids_kg end,
      notes = case when p_payload ? 'notes'
        then nullif(p_payload->>'notes', '')
        else notes end
  where id = p_expedition_id;

  return p_expedition_id;
end;
$$;

create or replace function public.admin_creer_livreur(
  p_profile_id uuid,
  p_nom text,
  p_telephone text,
  p_zone_affectation text,
  p_immatriculation text
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid;
begin
  if not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;
  if not exists (select 1 from public.profiles where id = p_profile_id) then
    raise exception 'PROFIL_INTROUVABLE';
  end if;

  update public.profiles
  set role = 'livreur',
      nom = p_nom,
      telephone = p_telephone,
      actif = true
  where id = p_profile_id;

  delete from public.clients where profile_id = p_profile_id;
  insert into public.livreurs (
    profile_id, zone_affectation, immatriculation, disponible
  )
  values (p_profile_id, p_zone_affectation, p_immatriculation, true)
  on conflict (profile_id) do update
  set zone_affectation = excluded.zone_affectation,
      immatriculation = excluded.immatriculation
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.admin_modifier_livreur(
  p_livreur_id uuid,
  p_payload jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_profile_id uuid;
begin
  if not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;
  select profile_id into v_profile_id
  from public.livreurs
  where id = p_livreur_id
  for update;
  if not found then
    raise exception 'LIVREUR_INTROUVABLE';
  end if;

  update public.livreurs
  set zone_affectation = case when p_payload ? 'zone_affectation'
        then nullif(p_payload->>'zone_affectation', '')
        else zone_affectation end,
      immatriculation = case when p_payload ? 'immatriculation'
        then nullif(p_payload->>'immatriculation', '')
        else immatriculation end,
      disponible = case when p_payload ? 'disponible'
        then (p_payload->>'disponible')::boolean
        else disponible end
  where id = p_livreur_id;

  if p_payload ? 'actif' then
    update public.profiles
    set actif = (p_payload->>'actif')::boolean
    where id = v_profile_id;
    if (p_payload->>'actif')::boolean = false then
      update public.livreurs set disponible = false where id = p_livreur_id;
    end if;
  end if;
  return p_livreur_id;
end;
$$;

create or replace function public.confirmer_paiement_expedition(
  p_expedition_id uuid,
  p_payload jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
  v_shipment public.expeditions%rowtype;
  v_payment_id uuid;
  v_pending_id uuid;
  v_amount numeric(12,2);
  v_paid numeric(12,2);
  v_status text;
  v_receipt text := 'REC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 16));
  v_code text;
  v_status_id uuid;
begin
  if not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;
  select e.* into v_shipment
  from public.expeditions e
  where e.id = p_expedition_id
  for update;
  if not found then
    raise exception 'EXPEDITION_INTROUVABLE';
  end if;
  if v_shipment.paiement_statut = 'paiement_confirme' then
    raise exception 'PAIEMENT_DEJA_CONFIRME';
  end if;

  if p_payload is null or not (p_payload ? 'montant')
     or p_payload->>'montant' is null then
    select id, montant into v_pending_id, v_amount
    from public.paiements
    where expedition_id = p_expedition_id and not confirme
    order by date_paiement desc
    limit 1
    for update;
    if not found then
      raise exception 'PAIEMENT_DECLARE_INTROUVABLE';
    end if;
  else
    v_amount := (p_payload->>'montant')::numeric;
  end if;

  if v_amount < 0 or v_amount > v_shipment.remaining_amount
     or (v_amount = 0 and v_shipment.remaining_amount > 0) then
    raise exception 'MONTANT_INVALIDE';
  end if;

  v_paid := v_shipment.amount_paid + v_amount;
  v_status := case
    when v_paid >= v_shipment.delivery_fee then 'paiement_confirme'
    when v_paid > 0 then 'paiement_partiel'
    else 'en_attente_paiement'
  end;

  if v_pending_id is not null then
    update public.paiements
    set confirme = true,
        confirme_par = v_actor,
        numero_recu = v_receipt
    where id = v_pending_id
    returning id into v_payment_id;
  else
    insert into public.paiements (
      expedition_id, montant, mode, reference, date_paiement,
      confirme, confirme_par, numero_recu
    )
    values (
      p_expedition_id, v_amount,
      coalesce(nullif(p_payload->>'mode', ''), 'autre'),
      nullif(p_payload->>'reference', ''),
      coalesce(nullif(p_payload->>'date_paiement', '')::timestamptz, now()),
      true, v_actor, v_receipt
    )
    returning id into v_payment_id;
  end if;

  update public.expeditions
  set amount_paid = v_paid,
      paiement_statut = v_status,
      paiement_confirme_le = now(),
      paiement_confirme_par = v_actor
  where id = p_expedition_id;

  if v_status = 'paiement_confirme' and v_shipment.delivery_person_id is not null
     and not exists (
       select 1 from public.attributions
       where expedition_id = p_expedition_id and active
     )
     and exists (
       select 1
       from public.livreurs l
       join public.profiles p on p.id = l.profile_id
       where l.id = v_shipment.delivery_person_id and l.disponible and p.actif
     ) then
    perform public.attribuer_expedition(
      p_expedition_id,
      v_shipment.delivery_person_id,
      'Attribution après confirmation du paiement'
    );
  elsif v_status = 'paiement_confirme' then
    select id into v_status_id
    from public.statuts
    where code = 'en_attente_prise_en_charge' and actif
    limit 1;
    if v_status_id is null then
      raise exception 'STATUT_PRISE_EN_CHARGE_INTROUVABLE';
    end if;
    if v_shipment.statut_id <> v_status_id
       and (select code from public.statuts where id = v_shipment.statut_id)
         = 'en_attente_paiement' then
      update public.expeditions set statut_id = v_status_id
      where id = p_expedition_id;
      insert into public.historiques_suivi (
        expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
      )
      values (
        p_expedition_id, v_shipment.statut_id, v_status_id, v_actor,
        'Paiement intégral confirmé; attribution à effectuer'
      );
    end if;
  end if;

  insert into public.notifications (profile_id, titre, message, type, data)
  select distinct c.profile_id, 'Paiement enregistré',
         'Un paiement a été confirmé pour le colis ' || v_shipment.numero_suivi,
         'paiement', jsonb_build_object('expedition_id', p_expedition_id)
  from public.clients c
  where c.id in (v_shipment.sender_id, v_shipment.receiver_id);

  return jsonb_build_object(
    'id', v_payment_id,
    'numero_suivi', v_shipment.numero_suivi,
    'amount_paid', v_paid,
    'remaining_amount', greatest(v_shipment.delivery_fee - v_paid, 0),
    'paiement_statut', v_status,
    'numero_recu', v_receipt
  );
end;
$$;

create or replace function public.changer_statut_expedition(
  p_expedition_id uuid,
  p_nouveau_code text,
  p_commentaire text default null
)
returns public.expeditions
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
  v_role text := public.app_role();
  v_shipment public.expeditions%rowtype;
  v_old_code text;
  v_old_status uuid;
  v_new_status uuid;
begin
  select e.* into v_shipment
  from public.expeditions e
  where e.id = p_expedition_id
  for update;
  if not found then
    raise exception 'EXPEDITION_INTROUVABLE';
  end if;

  if p_nouveau_code in ('livre', 'terminee') then
    raise exception 'CONFIRMATION_RESERVEE_DESTINATAIRE';
  end if;

  select code into v_old_code
  from public.statuts where id = v_shipment.statut_id;
  v_old_status := v_shipment.statut_id;
  if not (
    (v_old_code = 'enregistre' and p_nouveau_code = 'en_attente_attribution')
    or (v_old_code = 'en_attente_attribution' and p_nouveau_code = 'attribue')
    or (v_old_code = 'attribue' and p_nouveau_code in ('pris_en_charge', 'en_attente_attribution'))
    or (v_old_code = 'pris_en_charge' and p_nouveau_code = 'en_cours_livraison')
    or (v_old_code = 'en_cours_livraison' and p_nouveau_code in ('arrivee_destination', 'echec_livraison', 'livre'))
    or (v_old_code = 'echec_livraison' and p_nouveau_code in ('retourne', 'en_cours_livraison'))
    or (v_old_code = 'en_attente_paiement' and p_nouveau_code = 'annulee')
    or (v_old_code = 'en_attente_prise_en_charge' and p_nouveau_code in ('en_cours_livraison', 'annulee'))
  ) then
    raise exception 'TRANSITION_STATUT_INTERDITE';
  end if;

  if v_role = 'livreur' then
    if not exists (
      select 1
      from public.attributions a
      join public.livreurs l on l.id = a.livreur_id
      where a.expedition_id = p_expedition_id
        and a.active
        and l.profile_id = v_actor
    ) then
      raise exception 'EXPEDITION_NON_ATTRIBUEE';
    end if;
    if p_nouveau_code = 'arrivee_destination'
       and not exists (
         select 1
         from public.preuves_livraison p
         where p.expedition_id = p_expedition_id
           and p.livreur_id = public.app_livreur_id()
           and p.type in ('photo', 'signature')
           and nullif(trim(p.nom_recepteur), '') is not null
       ) then
      raise exception 'PREUVE_REQUISE';
    end if;
  elsif v_role <> 'admin' or not public.app_is_admin() then
    raise exception 'ACCES_INTERDIT';
  end if;

  select id into v_new_status
  from public.statuts
  where code = p_nouveau_code and actif
  limit 1;
  if v_new_status is null then
    raise exception 'STATUT_INTROUVABLE';
  end if;

  update public.expeditions
  set statut_id = v_new_status,
      date_livraison = case
        when p_nouveau_code in ('arrivee_destination', 'livre')
          then coalesce(date_livraison, now())
        else date_livraison
      end
  where id = p_expedition_id
  returning * into v_shipment;

  insert into public.historiques_suivi (
    expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
  )
  values (
    p_expedition_id, v_old_status, v_new_status, v_actor, p_commentaire
  );

  if p_nouveau_code in ('arrivee_destination', 'livre') then
    insert into public.notifications (profile_id, titre, message, type, data)
    select distinct c.profile_id, 'Colis arrivé à destination',
           'Le colis ' || v_shipment.numero_suivi || ' est arrivé à destination',
           'arrivee_destination', jsonb_build_object('expedition_id', p_expedition_id)
    from public.clients c
    where c.id in (v_shipment.sender_id, v_shipment.receiver_id);
  end if;
  return v_shipment;
end;
$$;

create or replace function public.confirmer_reception_expedition(
  p_expedition_id uuid,
  p_commentaire text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
  v_client_id uuid := public.app_client_id();
  v_shipment public.expeditions%rowtype;
  v_old_status uuid;
  v_new_status uuid;
  v_code text;
  v_confirm_id uuid;
  v_received_at timestamptz := now();
begin
  if public.app_role() <> 'client' or v_client_id is null then
    raise exception 'ACCES_INTERDIT';
  end if;
  select e.* into v_shipment
  from public.expeditions e
  where e.id = p_expedition_id
    and e.receiver_id = v_client_id
  for update;
  if not found then
    raise exception 'DESTINATAIRE_NON_AUTORISE';
  end if;

  select id, code into v_old_status, v_code
  from public.statuts where id = v_shipment.statut_id;
  if v_code = 'terminee' then
    raise exception 'RECEPTION_DEJA_CONFIRMEE';
  end if;
  if v_code not in ('arrivee_destination', 'livre') then
    raise exception 'ARRIVEE_NON_SIGNALEE';
  end if;
  select id into v_new_status from public.statuts
  where code = 'terminee' and actif limit 1;
  if v_new_status is null then
    raise exception 'STATUT_RECEPTION_INTROUVABLE';
  end if;

  insert into public.confirmations_reception (
    expedition_id, receiver_id, commentaire
  )
  values (p_expedition_id, v_client_id, p_commentaire)
  on conflict (expedition_id) do nothing
  returning id into v_confirm_id;
  if v_confirm_id is null then
    raise exception 'RECEPTION_DEJA_CONFIRMEE';
  end if;

  update public.expeditions
  set statut_id = v_new_status, received_at = v_received_at
  where id = p_expedition_id;
  insert into public.historiques_suivi (
    expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
  )
  values (
    p_expedition_id, v_old_status, v_new_status, v_actor,
    coalesce(p_commentaire, 'Réception confirmée par le destinataire')
  );

  insert into public.notifications (profile_id, titre, message, type, data)
  select distinct target.profile_id, 'Réception confirmée',
         'La réception du colis ' || v_shipment.numero_suivi || ' est confirmée',
         'confirmation_reception',
         jsonb_build_object('expedition_id', p_expedition_id)
  from (
    select c.profile_id from public.clients c where c.id = v_shipment.sender_id
    union all
    select l.profile_id from public.livreurs l where l.id = v_shipment.delivery_person_id
    union all
    select p.id from public.profiles p where p.role = 'admin' and p.actif
  ) target;

  return jsonb_build_object(
    'id', v_confirm_id,
    'expedition_id', p_expedition_id,
    'receiver_id', v_client_id,
    'confirme', true,
    'commentaire', p_commentaire,
    'received_at', v_received_at
  );
end;
$$;

create or replace function public.suivi_public(p_numero text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select jsonb_build_object(
    'expedition', jsonb_build_object(
      'id', e.id,
      'numero_suivi', e.numero_suivi,
      'description_contenu', e.description_contenu,
      'cree_le', e.cree_le,
      'date_livraison', e.date_livraison,
      'statuts', jsonb_build_object('code', s.code, 'libelle', s.libelle)
    ),
    'historique', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', h.id,
          'cree_le', h.cree_le,
          'nouveau_statut', jsonb_build_object(
            'code', hs.code, 'libelle', hs.libelle
          )
        )
        order by h.cree_le
      )
      from public.historiques_suivi h
      join public.statuts hs on hs.id = h.nouveau_statut_id
      where h.expedition_id = e.id
    ), '[]'::jsonb)
  )
  from public.expeditions e
  join public.statuts s on s.id = e.statut_id
  where e.numero_suivi = p_numero
  limit 1
$$;

revoke all on function public.app_insert_address(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.attribuer_expedition(uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.creer_expedition(jsonb) from public, anon, authenticated;
revoke all on function public.modifier_expedition(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.admin_creer_livreur(uuid, text, text, text, text) from public, anon, authenticated;
revoke all on function public.admin_modifier_livreur(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.confirmer_paiement_expedition(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.changer_statut_expedition(uuid, text, text) from public, anon, authenticated;
revoke all on function public.confirmer_reception_expedition(uuid, text) from public, anon, authenticated;
revoke all on function public.suivi_public(text) from public, anon, authenticated;

grant execute on function public.attribuer_expedition(uuid, uuid, text) to authenticated;
grant execute on function public.creer_expedition(jsonb) to authenticated;
grant execute on function public.modifier_expedition(uuid, jsonb) to authenticated;
grant execute on function public.admin_creer_livreur(uuid, text, text, text, text) to authenticated;
grant execute on function public.admin_modifier_livreur(uuid, jsonb) to authenticated;
grant execute on function public.confirmer_paiement_expedition(uuid, jsonb) to authenticated;
grant execute on function public.changer_statut_expedition(uuid, text, text) to authenticated;
grant execute on function public.confirmer_reception_expedition(uuid, text) to authenticated;
grant execute on function public.suivi_public(text) to anon, authenticated;

commit;
