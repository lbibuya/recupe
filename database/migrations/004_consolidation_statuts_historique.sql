begin;

-- Canonicalise l'historisation sur les statuts UUID du schema principal.
-- La migration doit s'executer apres 001_initial_schema.sql et 002_supabase_auth_storage.sql.

create or replace function public.fn_historiser_changement_statut()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  responsible_profile uuid;
begin
  if old.statut_id is not distinct from new.statut_id then
    return new;
  end if;

  responsible_profile := auth.uid();
  if responsible_profile is null then
    -- Le backend utilise la cle service_role. Il inscrit lui-meme le responsable.
    -- Pour une mise a jour authentifiee directement via Supabase, auth.uid() est disponible.
    return new;
  end if;

  insert into public.historiques_suivi (
    expedition_id,
    ancien_statut_id,
    nouveau_statut_id,
    profile_id,
    commentaire
  )
  values (
    new.id,
    old.statut_id,
    new.statut_id,
    responsible_profile,
    'Changement de statut'
  );

  if new.statut_id = (
    select id from public.statuts where code = 'livre' limit 1
  ) then
    new.date_livraison := coalesce(new.date_livraison, now());
  end if;

  return new;
end;
$$;

drop trigger if exists trg_historiser_changement_statut on public.expeditions;
create trigger trg_historiser_changement_statut
before update of statut_id on public.expeditions
for each row
when (old.statut_id is distinct from new.statut_id)
execute function public.fn_historiser_changement_statut();

-- Le meme trigger ne doit pas laisser deux historiques pour une seule transition.
drop trigger if exists trg_historiser_statut on public.expeditions;

alter table public.historiques_suivi enable row level security;

commit;
