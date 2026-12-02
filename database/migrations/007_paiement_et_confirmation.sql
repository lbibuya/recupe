begin;

alter table public.expeditions
  add column if not exists paiement_statut text not null default 'en_attente_paiement';

alter table public.expeditions
  drop constraint if exists expeditions_paiement_statut_check;

alter table public.expeditions
  add constraint expeditions_paiement_statut_check
  check (paiement_statut in ('en_attente_paiement', 'paiement_declare', 'paiement_confirme'));

alter table public.expeditions
  add column if not exists paiement_confirme_le timestamptz,
  add column if not exists paiement_confirme_par uuid references public.profiles(id) on delete restrict on update cascade;

update public.expeditions
set paiement_statut = 'en_attente_paiement'
where paiement_statut is null;

commit;
