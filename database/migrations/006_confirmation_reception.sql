begin;

create table if not exists public.confirmations_reception (
  id uuid primary key default gen_random_uuid(),
  expedition_id uuid not null unique references public.expeditions(id) on delete restrict,
  client_id uuid not null references public.clients(id) on delete restrict,
  confirme boolean not null default true,
  commentaire text,
  confirme_le timestamptz not null default now(),
  constraint confirmations_reception_client_expedition_unique unique (expedition_id, client_id)
);

create index if not exists confirmations_reception_client_idx on public.confirmations_reception(client_id, confirme_le desc);
alter table public.confirmations_reception enable row level security;

drop policy if exists confirmations_reception_select on public.confirmations_reception;
create policy confirmations_reception_select on public.confirmations_reception for select using (public.app_is_admin() or client_id = public.app_client_id());
drop policy if exists confirmations_reception_insert on public.confirmations_reception;
create policy confirmations_reception_insert on public.confirmations_reception for insert with check (client_id = public.app_client_id());

commit;
