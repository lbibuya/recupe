begin;

create or replace function public.attribuer_expedition(
  p_expedition_id uuid,
  p_livreur_id uuid,
  p_profile_id uuid,
  p_motif text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old_status uuid;
  v_status uuid;
  v_attribution uuid;
begin
  select statut_id into v_old_status
  from public.expeditions
  where id = p_expedition_id
  for update;

  if not found then
    raise exception 'EXPEDITION_INTROUVABLE';
  end if;

  select id into v_status
  from public.statuts
  where code = 'attribue' and actif
  limit 1;

  if v_status is null then
    raise exception 'STATUT_ATTRIBUE_INTROUVABLE';
  end if;

  if not exists (
    select 1 from public.livreurs
    where id = p_livreur_id and disponible
  ) then
    raise exception 'LIVREUR_INTROUVABLE';
  end if;

  update public.attributions
  set active = false,
      date_fin = now(),
      motif_reattribution = coalesce(p_motif, motif_reattribution)
  where expedition_id = p_expedition_id and active;

  insert into public.attributions (
    expedition_id,
    livreur_id,
    attribuee_par,
    active,
    motif_reattribution
  )
  values (
    p_expedition_id,
    p_livreur_id,
    p_profile_id,
    true,
    p_motif
  )
  returning id into v_attribution;

  update public.expeditions
  set statut_id = v_status,
      modifie_le = now()
  where id = p_expedition_id;

  insert into public.historiques_suivi (
    expedition_id,
    ancien_statut_id,
    nouveau_statut_id,
    profile_id,
    commentaire
  )
  values (
    p_expedition_id,
    v_old_status,
    v_status,
    p_profile_id,
    coalesce(p_motif, 'Colis attribue')
  );

  insert into public.notifications (
    profile_id,
    titre,
    message,
    type,
    data
  )
  select
    l.profile_id,
    'Nouvelle attribution',
    'Une expedition vous a ete attribuee',
    'attribution',
    jsonb_build_object('expedition_id', p_expedition_id)
  from public.livreurs l
  where l.id = p_livreur_id;

  return v_attribution;
end;
$$;

create or replace function public.changer_statut_expedition(
  p_expedition_id uuid,
  p_nouveau_code text,
  p_profile_id uuid,
  p_commentaire text default null
)
returns public.expeditions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old_status uuid;
  v_new_status uuid;
  v_old_code text;
  v_expedition public.expeditions%rowtype;
begin
  select e.*
  into v_expedition
  from public.expeditions e
  where e.id = p_expedition_id
  for update;

  if v_expedition.id is null then
    raise exception 'EXPEDITION_INTROUVABLE';
  end if;

  select s.code
  into v_old_code
  from public.statuts s
  where s.id = v_expedition.statut_id;

  select id into v_new_status
  from public.statuts
  where code = p_nouveau_code and actif
  limit 1;

  if v_new_status is null then
    raise exception 'STATUT_INTROUVABLE';
  end if;

  v_old_status := v_expedition.statut_id;

  update public.expeditions
  set statut_id = v_new_status,
      date_livraison = case
        when p_nouveau_code = 'livre' then coalesce(date_livraison, now())
        else date_livraison
      end,
      modifie_le = now()
  where id = p_expedition_id
  returning * into v_expedition;

  insert into public.historiques_suivi (
    expedition_id,
    ancien_statut_id,
    nouveau_statut_id,
    profile_id,
    commentaire
  )
  values (
    p_expedition_id,
    v_old_status,
    v_new_status,
    p_profile_id,
    p_commentaire
  );

  if p_nouveau_code = 'livre' then
    insert into public.notifications (
      profile_id,
      titre,
      message,
      type,
      data
    )
    select
      c.profile_id,
      'Colis livre',
      'Votre colis a ete livre',
      'livraison',
      jsonb_build_object('expedition_id', p_expedition_id)
    from public.expeditions e
    join public.clients c on c.id = e.client_id
    where e.id = p_expedition_id;
  end if;

  return v_expedition;
end;
$$;

grant execute on function public.attribuer_expedition(uuid, uuid, uuid, text) to service_role;
grant execute on function public.changer_statut_expedition(uuid, text, uuid, text) to service_role;

commit;
