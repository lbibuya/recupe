begin;

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade on update cascade,
  role text not null check (role in ('admin', 'livreur', 'client')),
  nom text not null,
  telephone text,
  avatar_url text,
  actif boolean not null default true,
  cree_le timestamptz not null default now(),
  modifie_le timestamptz not null default now()
);

create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles(id) on delete cascade on update cascade,
  entreprise text,
  adresse_facturation text,
  cree_le timestamptz not null default now()
);

create table if not exists public.livreurs (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles(id) on delete cascade on update cascade,
  zone_affectation text,
  disponible boolean not null default true,
  immatriculation text,
  cree_le timestamptz not null default now()
);

create table if not exists public.adresses (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid references public.profiles(id) on delete set null on update cascade,
  libelle text,
  ligne1 text not null,
  ligne2 text,
  ville text not null,
  region text,
  code_postal text,
  pays text not null,
  latitude numeric(9,6),
  longitude numeric(9,6),
  cree_le timestamptz not null default now()
);

create table if not exists public.statuts (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  libelle text not null,
  ordre integer not null,
  actif boolean not null default true,
  constraint statuts_code_check check (
    code in ('enregistre', 'en_attente_attribution', 'attribue', 'pris_en_charge',
             'en_cours_livraison', 'livre', 'echec_livraison', 'retourne')
  )
);

create table if not exists public.expeditions (
  id uuid primary key default gen_random_uuid(),
  numero_suivi text not null unique,
  client_id uuid not null references public.clients(id) on delete restrict on update cascade,
  adresse_expedition_id uuid not null references public.adresses(id) on delete restrict on update cascade,
  adresse_destination_id uuid not null references public.adresses(id) on delete restrict on update cascade,
  statut_id uuid not null references public.statuts(id) on delete restrict on update cascade,
  description_contenu text,
  poids_kg numeric(10,3),
  notes text,
  paiement_statut text not null default 'en_attente_paiement'
    check (paiement_statut in ('en_attente_paiement', 'paiement_declare', 'paiement_confirme')),
  paiement_confirme_le timestamptz,
  paiement_confirme_par uuid references public.profiles(id) on delete restrict on update cascade,
  date_livraison timestamptz,
  cree_le timestamptz not null default now(),
  modifie_le timestamptz not null default now(),
  constraint expeditions_poids_check check (poids_kg is null or poids_kg >= 0),
  constraint expeditions_adresses_distinctes_check check (adresse_expedition_id <> adresse_destination_id)
);

create table if not exists public.attributions (
  id uuid primary key default gen_random_uuid(),
  expedition_id uuid not null references public.expeditions(id) on delete restrict on update cascade,
  livreur_id uuid not null references public.livreurs(id) on delete restrict on update cascade,
  attribuee_par uuid not null references public.profiles(id) on delete restrict on update cascade,
  date_attribution timestamptz not null default now(),
  date_fin timestamptz,
  active boolean not null default true,
  motif_reattribution text,
  constraint attributions_dates_check check (date_fin is null or date_fin >= date_attribution)
);

create unique index if not exists attributions_une_active_unique
  on public.attributions(expedition_id) where active;

create table if not exists public.historiques_suivi (
  id uuid primary key default gen_random_uuid(),
  expedition_id uuid not null references public.expeditions(id) on delete restrict on update cascade,
  ancien_statut_id uuid references public.statuts(id) on delete restrict on update cascade,
  nouveau_statut_id uuid not null references public.statuts(id) on delete restrict on update cascade,
  profile_id uuid not null references public.profiles(id) on delete restrict on update cascade,
  commentaire text,
  cree_le timestamptz not null default now()
);

create table if not exists public.preuves_livraison (
  id uuid primary key default gen_random_uuid(),
  expedition_id uuid not null references public.expeditions(id) on delete restrict on update cascade,
  livreur_id uuid not null references public.livreurs(id) on delete restrict on update cascade,
  type text not null check (type in ('photo', 'signature', 'document')),
  storage_bucket text not null,
  storage_path text not null,
  nom_recepteur text,
  metadata jsonb not null default '{}'::jsonb,
  cree_le timestamptz not null default now(),
  constraint preuves_path_unique unique (expedition_id, storage_path)
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade on update cascade,
  titre text not null,
  message text not null,
  type text not null,
  data jsonb not null default '{}'::jsonb,
  lue boolean not null default false,
  cree_le timestamptz not null default now()
);

create index if not exists profiles_role_actif_idx on public.profiles(role, actif);
create index if not exists expeditions_numero_suivi_idx on public.expeditions(numero_suivi);
create index if not exists expeditions_client_statut_date_idx on public.expeditions(client_id, statut_id, cree_le desc);
create index if not exists expeditions_statut_date_idx on public.expeditions(statut_id, cree_le desc);
create index if not exists attributions_livreur_active_idx on public.attributions(livreur_id, active);
create index if not exists attributions_expedition_active_idx on public.attributions(expedition_id, active);
create index if not exists historiques_expedition_date_idx on public.historiques_suivi(expedition_id, cree_le desc);
create index if not exists preuves_expedition_idx on public.preuves_livraison(expedition_id);
create index if not exists notifications_profile_lue_date_idx on public.notifications(profile_id, lue, cree_le desc);
create index if not exists adresses_profile_idx on public.adresses(profile_id);

create or replace function public.set_modifie_le()
returns trigger language plpgsql set search_path = public as $$
begin
  new.modifie_le = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_modifie_le on public.profiles;
create trigger profiles_set_modifie_le before update on public.profiles
for each row execute function public.set_modifie_le();

drop trigger if exists expeditions_set_modifie_le on public.expeditions;
create trigger expeditions_set_modifie_le before update on public.expeditions
for each row execute function public.set_modifie_le();

create or replace function public.app_role()
returns text language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid() and actif = true
$$;

create or replace function public.app_is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.app_role() = 'admin', false)
$$;

create or replace function public.app_client_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.clients where profile_id = auth.uid() limit 1
$$;

create or replace function public.app_livreur_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.livreurs where profile_id = auth.uid() limit 1
$$;

alter table public.profiles enable row level security;
alter table public.clients enable row level security;
alter table public.livreurs enable row level security;
alter table public.adresses enable row level security;
alter table public.statuts enable row level security;
alter table public.expeditions enable row level security;
alter table public.attributions enable row level security;
alter table public.historiques_suivi enable row level security;
alter table public.preuves_livraison enable row level security;
alter table public.notifications enable row level security;

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select
using (id = auth.uid() or public.app_is_admin());

drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update
using (id = auth.uid() or public.app_is_admin())
with check (id = auth.uid() or public.app_is_admin());

drop policy if exists clients_select on public.clients;
create policy clients_select on public.clients for select
using (profile_id = auth.uid() or public.app_is_admin());

drop policy if exists clients_insert_admin on public.clients;
create policy clients_insert_admin on public.clients for insert
with check (public.app_is_admin());

drop policy if exists clients_update_admin on public.clients;
create policy clients_update_admin on public.clients for update
using (public.app_is_admin()) with check (public.app_is_admin());

drop policy if exists livreurs_select on public.livreurs;
create policy livreurs_select on public.livreurs for select
using (profile_id = auth.uid() or public.app_is_admin());

drop policy if exists livreurs_insert_admin on public.livreurs;
create policy livreurs_insert_admin on public.livreurs for insert
with check (public.app_is_admin());

drop policy if exists livreurs_update_admin on public.livreurs;
create policy livreurs_update_admin on public.livreurs for update
using (public.app_is_admin()) with check (public.app_is_admin());

drop policy if exists statuts_authenticated_read on public.statuts;
create policy statuts_authenticated_read on public.statuts for select to authenticated
using (actif);

drop policy if exists adresses_select on public.adresses;
create policy adresses_select on public.adresses for select
using (
  public.app_is_admin()
  or profile_id = auth.uid()
  or exists (
    select 1 from public.expeditions e
    where e.client_id = public.app_client_id()
      and (e.adresse_expedition_id = adresses.id or e.adresse_destination_id = adresses.id)
  )
  or exists (
    select 1 from public.expeditions e
    join public.attributions a on a.expedition_id = e.id
    where a.livreur_id = public.app_livreur_id()
      and a.active
      and (e.adresse_expedition_id = adresses.id or e.adresse_destination_id = adresses.id)
  )
);

drop policy if exists adresses_insert_admin on public.adresses;
create policy adresses_insert_admin on public.adresses for insert
with check (public.app_is_admin());

drop policy if exists adresses_update_admin on public.adresses;
create policy adresses_update_admin on public.adresses for update
using (public.app_is_admin()) with check (public.app_is_admin());

drop policy if exists expeditions_select on public.expeditions;
create policy expeditions_select on public.expeditions for select
using (
  public.app_is_admin()
  or client_id = public.app_client_id()
  or exists (
    select 1 from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id() and a.active
  )
);

drop policy if exists expeditions_insert_admin on public.expeditions;
create policy expeditions_insert_admin on public.expeditions for insert
with check (public.app_is_admin());

drop policy if exists expeditions_update_admin on public.expeditions;
create policy expeditions_update_admin on public.expeditions for update
using (public.app_is_admin()) with check (public.app_is_admin());

drop policy if exists expeditions_update_livreur on public.expeditions;
create policy expeditions_update_livreur on public.expeditions for update
using (
  exists (
    select 1 from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id() and a.active
  )
)
with check (
  exists (
    select 1 from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id() and a.active
  )
);

drop policy if exists attributions_select on public.attributions;
create policy attributions_select on public.attributions for select
using (public.app_is_admin() or livreur_id = public.app_livreur_id());

drop policy if exists attributions_insert_admin on public.attributions;
create policy attributions_insert_admin on public.attributions for insert
with check (public.app_is_admin());

drop policy if exists attributions_update_admin on public.attributions;
create policy attributions_update_admin on public.attributions for update
using (public.app_is_admin()) with check (public.app_is_admin());

drop policy if exists historiques_select on public.historiques_suivi;
create policy historiques_select on public.historiques_suivi for select
using (
  public.app_is_admin()
  or exists (
    select 1 from public.expeditions e
    where e.id = historiques_suivi.expedition_id and e.client_id = public.app_client_id()
  )
  or exists (
    select 1 from public.attributions a
    where a.expedition_id = historiques_suivi.expedition_id
      and a.livreur_id = public.app_livreur_id() and a.active
  )
);

drop policy if exists historiques_insert on public.historiques_suivi;
create policy historiques_insert on public.historiques_suivi for insert
with check (
  public.app_is_admin()
  or exists (
    select 1 from public.attributions a
    where a.expedition_id = historiques_suivi.expedition_id
      and a.livreur_id = public.app_livreur_id() and a.active
  )
);

drop policy if exists preuves_select on public.preuves_livraison;
create policy preuves_select on public.preuves_livraison for select
using (
  public.app_is_admin()
  or livreur_id = public.app_livreur_id()
  or exists (
    select 1 from public.expeditions e
    join public.statuts s on s.id = e.statut_id
    where e.id = preuves_livraison.expedition_id
      and e.client_id = public.app_client_id() and s.code = 'livre'
  )
);

drop policy if exists preuves_insert_livreur on public.preuves_livraison;
create policy preuves_insert_livreur on public.preuves_livraison for insert
with check (
  public.app_is_admin()
  or (
    livreur_id = public.app_livreur_id()
    and exists (
      select 1 from public.attributions a
      where a.expedition_id = preuves_livraison.expedition_id
        and a.livreur_id = preuves_livraison.livreur_id and a.active
    )
  )
);

drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications for select
using (profile_id = auth.uid() or public.app_is_admin());

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications for update
using (profile_id = auth.uid() or public.app_is_admin())
with check (profile_id = auth.uid() or public.app_is_admin());

drop policy if exists notifications_insert on public.notifications;
create policy notifications_insert on public.notifications for insert
with check (public.app_is_admin());

insert into storage.buckets (id, name, public)
values ('preuves-livraison', 'preuves-livraison', false)
on conflict (id) do update set public = false;

commit;
