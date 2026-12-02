begin;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_role text;
  display_name text;
begin
  -- L'inscription publique ne peut creer que des clients.
  -- Les comptes livreur/admin sont promus par une fonction SQL reservee
  -- a l'administration; les metadata Auth ne determinent jamais le role.
  requested_role := 'client';
  display_name := coalesce(
    nullif(new.raw_user_meta_data->>'nom', ''),
    nullif(new.email, ''),
    'Utilisateur'
  );

  if requested_role not in ('admin', 'livreur', 'client') then
    requested_role := 'client';
  end if;

  insert into public.profiles (id, role, nom, telephone, actif)
  values (
    new.id,
    requested_role,
    display_name,
    new.raw_user_meta_data->>'telephone',
    true
  )
  on conflict (id) do nothing;

  if requested_role = 'client' then
    insert into public.clients (profile_id)
    values (new.id)
    on conflict (profile_id) do nothing;
  elsif requested_role = 'livreur' then
    insert into public.livreurs (profile_id)
    values (new.id)
    on conflict (profile_id) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'preuves-livraison',
  'preuves-livraison',
  false,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
on conflict (id) do update
set public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists preuves_storage_select_owner on storage.objects;
create policy preuves_storage_select_owner
on storage.objects for select
to authenticated
using (
  bucket_id = 'preuves-livraison'
  and (
    public.app_is_admin()
    or (storage.foldername(name))[1] = public.app_livreur_id()::text
  )
);

drop policy if exists preuves_storage_insert_livreur on storage.objects;
create policy preuves_storage_insert_livreur
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'preuves-livraison'
  and (
    public.app_is_admin()
    or (storage.foldername(name))[1] = public.app_livreur_id()::text
  )
);

drop policy if exists preuves_storage_update_livreur on storage.objects;
create policy preuves_storage_update_livreur
on storage.objects for update
to authenticated
using (
  bucket_id = 'preuves-livraison'
  and public.app_is_admin()
)
with check (
  bucket_id = 'preuves-livraison'
  and public.app_is_admin()
);

drop policy if exists preuves_storage_delete_admin on storage.objects;
create policy preuves_storage_delete_admin
on storage.objects for delete
to authenticated
using (
  bucket_id = 'preuves-livraison'
  and public.app_is_admin()
);

commit;
