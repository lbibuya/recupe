begin;

do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'expeditions'
      and column_name = 'client_id'
  ) and not exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'expeditions'
      and column_name = 'sender_id'
  ) then
    alter table public.expeditions rename column client_id to sender_id;
  end if;
end;
$$;

alter table public.expeditions
  add column if not exists receiver_id uuid references public.clients(id) on delete restrict on update cascade,
  add column if not exists delivery_person_id uuid references public.livreurs(id) on delete restrict on update cascade,
  add column if not exists type_colis text,
  add column if not exists dimensions jsonb,
  add column if not exists valeur_declaree numeric(12, 2),
  add column if not exists delivery_fee numeric(12, 2) not null default 0,
  add column if not exists amount_paid numeric(12, 2) not null default 0,
  add column if not exists remaining_amount numeric(12, 2)
    generated always as (greatest(delivery_fee - amount_paid, 0)) stored,
  add column if not exists received_at timestamptz;

alter table public.expeditions
  drop constraint if exists expeditions_paiement_statut_check;
alter table public.expeditions
  add constraint expeditions_paiement_statut_check
  check (paiement_statut in (
    'en_attente_paiement', 'paiement_declare', 'paiement_partiel', 'paiement_confirme'
  ));
alter table public.expeditions
  drop constraint if exists expeditions_amounts_check;
alter table public.expeditions
  add constraint expeditions_amounts_check
  check (
    delivery_fee >= 0
    and amount_paid >= 0
    and amount_paid <= delivery_fee
    and (valeur_declaree is null or valeur_declaree >= 0)
  );

alter table public.adresses
  add column if not exists province text,
  add column if not exists commune text,
  add column if not exists quartier text,
  add column if not exists avenue text,
  add column if not exists numero_parcelle text,
  add column if not exists telephone text,
  add column if not exists instructions text;

update public.expeditions e
set receiver_id = receiver.id
from public.adresses destination
join public.clients receiver on receiver.profile_id = destination.profile_id
where e.adresse_destination_id = destination.id
  and e.receiver_id is null;

update public.expeditions e
set delivery_person_id = assignment.livreur_id
from public.attributions assignment
where assignment.expedition_id = e.id
  and assignment.active
  and e.delivery_person_id is null;

alter table public.confirmations_reception
  rename column client_id to receiver_id;
update public.confirmations_reception r
set receiver_id = e.receiver_id
from public.expeditions e
where e.id = r.expedition_id
  and e.receiver_id is not null;

alter table public.statuts
  drop constraint if exists statuts_code_check;
alter table public.statuts
  add constraint statuts_code_check
  check (code in (
    'enregistre', 'en_attente_attribution', 'attribue', 'pris_en_charge',
    'en_cours_livraison', 'livre', 'echec_livraison', 'retourne',
    'en_attente_paiement', 'en_attente_prise_en_charge',
    'arrivee_destination', 'terminee', 'annulee'
  ));

insert into public.statuts (code, libelle, ordre, actif)
values
  ('en_attente_paiement', 'En attente de paiement', 10, true),
  ('en_attente_prise_en_charge', 'En attente de prise en charge', 20, true),
  ('arrivee_destination', 'Arrivée à destination', 50, true),
  ('terminee', 'Terminée', 60, true),
  ('annulee', 'Annulée', 70, true)
on conflict (code) do update
set libelle = excluded.libelle,
    ordre = excluded.ordre,
    actif = true;

create table if not exists public.paiements (
  id uuid primary key default gen_random_uuid(),
  expedition_id uuid not null references public.expeditions(id) on delete restrict on update cascade,
  montant numeric(12, 2) not null check (montant >= 0),
  devise text not null default 'XOF' check (devise = 'XOF'),
  mode text not null check (mode in ('especes', 'mobile_money', 'virement', 'carte', 'autre')),
  reference text,
  date_paiement timestamptz not null default now(),
  confirme boolean not null default false,
  confirme_par uuid references public.profiles(id) on delete restrict on update cascade,
  numero_recu text unique,
  cree_le timestamptz not null default now(),
  constraint paiements_confirmation_check
    check (not confirme or (confirme_par is not null and numero_recu is not null))
);

create index if not exists paiements_expedition_date_idx
  on public.paiements(expedition_id, date_paiement desc);
create index if not exists expeditions_receiver_statut_date_idx
  on public.expeditions(receiver_id, statut_id, cree_le desc);
create index if not exists expeditions_delivery_person_statut_date_idx
  on public.expeditions(delivery_person_id, statut_id, cree_le desc);

alter table public.paiements enable row level security;
alter table public.confirmations_reception enable row level security;

drop policy if exists confirmations_reception_select on public.confirmations_reception;
create policy confirmations_reception_select on public.confirmations_reception for select
using (
  public.app_is_admin()
  or receiver_id = public.app_client_id()
  or exists (
    select 1 from public.expeditions e
    where e.id = confirmations_reception.expedition_id
      and e.sender_id = public.app_client_id()
  )
);
drop policy if exists confirmations_reception_insert on public.confirmations_reception;
drop policy if exists confirmations_reception_update on public.confirmations_reception;

drop policy if exists paiements_select on public.paiements;
create policy paiements_select on public.paiements for select
using (
  public.app_is_admin()
  or exists (
    select 1 from public.expeditions e
    where e.id = paiements.expedition_id
      and (
        e.sender_id = public.app_client_id()
        or e.receiver_id = public.app_client_id()
      )
  )
);

drop policy if exists adresses_select on public.adresses;
create policy adresses_select on public.adresses for select
using (
  public.app_is_admin()
  or profile_id = auth.uid()
  or exists (
    select 1 from public.expeditions e
    where (e.sender_id = public.app_client_id() or e.receiver_id = public.app_client_id())
      and (e.adresse_expedition_id = adresses.id or e.adresse_destination_id = adresses.id)
  )
  or exists (
    select 1
    from public.expeditions e
    join public.attributions a on a.expedition_id = e.id and a.active
    where e.delivery_person_id = public.app_livreur_id()
      and a.livreur_id = public.app_livreur_id()
      and (e.adresse_expedition_id = adresses.id or e.adresse_destination_id = adresses.id)
  )
);

drop policy if exists expeditions_select on public.expeditions;
create policy expeditions_select on public.expeditions for select
using (
  public.app_is_admin()
  or sender_id = public.app_client_id()
  or receiver_id = public.app_client_id()
  or exists (
    select 1 from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id()
      and a.active
  )
);

drop policy if exists expeditions_update_livreur on public.expeditions;
drop policy if exists historiques_select on public.historiques_suivi;
create policy historiques_select on public.historiques_suivi for select
using (
  public.app_is_admin()
  or exists (
    select 1 from public.expeditions e
    where e.id = historiques_suivi.expedition_id
      and (e.sender_id = public.app_client_id() or e.receiver_id = public.app_client_id())
  )
  or exists (
    select 1 from public.attributions a
    where a.expedition_id = historiques_suivi.expedition_id
      and a.livreur_id = public.app_livreur_id()
      and a.active
  )
);

drop policy if exists preuves_select on public.preuves_livraison;
create policy preuves_select on public.preuves_livraison for select
using (
  public.app_is_admin()
  or livreur_id = public.app_livreur_id()
  or exists (
    select 1
    from public.expeditions e
    join public.statuts s on s.id = e.statut_id
    where e.id = preuves_livraison.expedition_id
      and (e.sender_id = public.app_client_id() or e.receiver_id = public.app_client_id())
      and s.code in ('arrivee_destination', 'terminee', 'livre')
  )
);

revoke insert, update, delete on public.expeditions from anon, authenticated;
revoke insert, update, delete on public.attributions from anon, authenticated;
revoke insert, update, delete on public.paiements from anon, authenticated;
revoke insert, update, delete on public.confirmations_reception from anon, authenticated;
revoke update on public.profiles from authenticated;
grant update (nom, telephone, avatar_url) on public.profiles to authenticated;
revoke update on public.notifications from authenticated;
grant update (lue) on public.notifications to authenticated;
grant select on public.expeditions, public.paiements, public.confirmations_reception to authenticated;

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
    and paiement_statut = 'paiement_confirme'
    and amount_paid >= delivery_fee
  for update;

  if not found then
    raise exception 'EXPEDITION_INTROUVABLE_OU_PAIEMENT_INCOMPLET';
  end if;

  if not exists (
    select 1 from public.livreurs l
    join public.profiles p on p.id = l.profile_id
    where l.id = p_livreur_id and l.disponible and p.actif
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
  ) values (
    p_expedition_id, p_livreur_id, p_profile_id, true, p_motif
  ) returning id into v_attribution;

  update public.expeditions
  set delivery_person_id = p_livreur_id,
      statut_id = v_status,
      modifie_le = now()
  where id = p_expedition_id;

  if v_old_status is distinct from v_status then
    insert into public.historiques_suivi (
      expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
    ) values (
      p_expedition_id, v_old_status, v_status, p_profile_id,
      coalesce(p_motif, 'Livreur attribué')
    );
  else
    insert into public.historiques_suivi (
      expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
    ) values (
      p_expedition_id, v_old_status, v_status, p_profile_id, 'Livreur attribué'
    );
  end if;

  insert into public.notifications (profile_id, titre, message, type, data)
  select l.profile_id, 'Nouvelle mission', 'Une livraison vous a été attribuée',
         'attribution', jsonb_build_object('expedition_id', p_expedition_id)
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
  v_expedition public.expeditions%rowtype;
begin
  select e.* into v_expedition
  from public.expeditions e
  where e.id = p_expedition_id
  for update;

  if v_expedition.id is null then
    raise exception 'EXPEDITION_INTROUVABLE';
  end if;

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
        when p_nouveau_code in ('arrivee_destination', 'livre')
          then coalesce(date_livraison, now())
        else date_livraison
      end,
      modifie_le = now()
  where id = p_expedition_id
  returning * into v_expedition;

  insert into public.historiques_suivi (
    expedition_id, ancien_statut_id, nouveau_statut_id, profile_id, commentaire
  ) values (
    p_expedition_id, v_old_status, v_new_status, p_profile_id, p_commentaire
  );

  if p_nouveau_code in ('arrivee_destination', 'livre') then
    insert into public.notifications (profile_id, titre, message, type, data)
    select distinct c.profile_id, 'Colis arrivé à destination',
           'Le colis ' || v_expedition.numero_suivi || ' est arrivé à destination',
           'arrivee_destination', jsonb_build_object('expedition_id', p_expedition_id)
    from public.clients c
    where c.id in (v_expedition.sender_id, v_expedition.receiver_id);
  end if;

  return v_expedition;
end;
$$;

grant execute on function public.attribuer_expedition(uuid, uuid, uuid, text) to service_role;
grant execute on function public.changer_statut_expedition(uuid, text, uuid, text) to service_role;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'expeditions'
    ) then
      alter publication supabase_realtime add table public.expeditions;
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'notifications'
    ) then
      alter publication supabase_realtime add table public.notifications;
    end if;
  end if;
end;
$$;

commit;
