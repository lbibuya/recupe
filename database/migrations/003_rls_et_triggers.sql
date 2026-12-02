begin;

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
    select 1
    from public.expeditions e
    where e.client_id = public.app_client_id()
      and (e.adresse_expedition_id = adresses.id or e.adresse_destination_id = adresses.id)
  )
  or exists (
    select 1
    from public.expeditions e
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
    select 1
    from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id()
      and a.active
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
    select 1
    from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id()
      and a.active
  )
)
with check (
  exists (
    select 1
    from public.attributions a
    where a.expedition_id = expeditions.id
      and a.livreur_id = public.app_livreur_id()
      and a.active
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
    select 1
    from public.expeditions e
    where e.id = historiques_suivi.expedition_id
      and e.client_id = public.app_client_id()
  )
  or exists (
    select 1
    from public.attributions a
    where a.expedition_id = historiques_suivi.expedition_id
      and a.livreur_id = public.app_livreur_id()
      and a.active
  )
);

drop policy if exists historiques_insert on public.historiques_suivi;
create policy historiques_insert on public.historiques_suivi for insert
with check (
  public.app_is_admin()
  or exists (
    select 1
    from public.attributions a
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
      and e.client_id = public.app_client_id()
      and s.code = 'livre'
  )
);

drop policy if exists preuves_insert_livreur on public.preuves_livraison;
create policy preuves_insert_livreur on public.preuves_livraison for insert
with check (
  public.app_is_admin()
  or (
    livreur_id = public.app_livreur_id()
    and exists (
      select 1
      from public.attributions a
      where a.expedition_id = preuves_livraison.expedition_id
        and a.livreur_id = preuves_livraison.livreur_id
        and a.active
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

commit;
