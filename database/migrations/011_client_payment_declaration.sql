begin;

create or replace function public.modifier_profil_client(
  p_nom text,
  p_telephone text,
  p_adresse_facturation text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_client_id uuid := public.app_client_id();
begin
  if public.app_role() <> 'client' or v_client_id is null then
    raise exception 'ACCES_INTERDIT';
  end if;
  if nullif(trim(p_nom), '') is null then
    raise exception 'NOM_OBLIGATOIRE';
  end if;
  update public.profiles
  set nom = trim(p_nom), telephone = nullif(trim(p_telephone), '')
  where id = auth.uid();
  update public.clients
  set adresse_facturation = nullif(trim(p_adresse_facturation), '')
  where id = v_client_id;
end;
$$;

create or replace function public.declarer_paiement_expedition(
  p_expedition_id uuid,
  p_montant numeric,
  p_mode text,
  p_reference text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_client_id uuid := public.app_client_id();
  v_shipment public.expeditions%rowtype;
  v_pending numeric(12,2);
  v_payment_id uuid;
begin
  if public.app_role() <> 'client' or v_client_id is null then
    raise exception 'ACCES_INTERDIT';
  end if;
  if p_mode is null or p_mode not in ('especes', 'mobile_money', 'virement', 'carte', 'autre') then
    raise exception 'MODE_PAIEMENT_INVALIDE';
  end if;
  if p_montant is null or p_montant < 0.01 or p_montant <> round(p_montant, 2) then
    raise exception 'MONTANT_INVALIDE';
  end if;

  select e.* into v_shipment
  from public.expeditions e
  where e.id = p_expedition_id
    and (e.sender_id = v_client_id or e.receiver_id = v_client_id)
  for update;
  if not found then
    raise exception 'EXPEDITION_NON_AUTORISEE';
  end if;
  if v_shipment.paiement_statut = 'paiement_confirme' then
    raise exception 'PAIEMENT_DEJA_CONFIRME';
  end if;

  select coalesce(sum(p.montant), 0) into v_pending
  from public.paiements p
  where p.expedition_id = p_expedition_id and not p.confirme;
  if p_montant > greatest(v_shipment.delivery_fee - v_shipment.amount_paid - v_pending, 0) then
    raise exception 'MONTANT_SUPERIEUR_AU_SOLDE';
  end if;

  insert into public.paiements (
    expedition_id, montant, mode, reference, date_paiement, confirme
  ) values (
    p_expedition_id, round(p_montant, 2), p_mode, nullif(trim(p_reference), ''), now(), false
  ) returning id into v_payment_id;

  update public.expeditions
  set paiement_statut = 'paiement_declare'
  where id = p_expedition_id;
  return v_payment_id;
end;
$$;

revoke all on function public.declarer_paiement_expedition(uuid, numeric, text, text)
  from public, anon, authenticated;
grant execute on function public.declarer_paiement_expedition(uuid, numeric, text, text)
  to authenticated;
revoke all on function public.modifier_profil_client(text, text, text)
  from public, anon, authenticated;
grant execute on function public.modifier_profil_client(text, text, text)
  to authenticated;

commit;
