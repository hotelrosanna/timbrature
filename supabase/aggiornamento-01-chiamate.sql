-- =====================================================================
-- AGGIORNAMENTO 01 – Dipendenti a chiamata, chiamate, note, eliminazione
-- ---------------------------------------------------------------------
-- Da incollare UNA VOLTA nel SQL Editor del progetto Supabase di
-- Hotel Rosanna (Dashboard -> SQL Editor -> New query -> Run).
-- Si può rieseguire senza danni.
-- =====================================================================

-- Dipendente "a chiamata" (si può creare anche senza badge)
alter table public.dipendenti add column if not exists a_chiamata boolean not null default false;
alter table public.dipendenti alter column badge drop not null;

-- Eliminando un dipendente si cancellano anche le sue timbrature
-- (prima il database lo impediva)
alter table public.timbrature drop constraint if exists timbrature_dip_id_fkey;
alter table public.timbrature add constraint timbrature_dip_id_fkey
  foreign key (dip_id) references public.dipendenti(id) on delete cascade;

-- Giorni in cui un dipendente a chiamata è stato chiamato (uno per giorno)
create table if not exists public.chiamate (
  id     uuid primary key default gen_random_uuid(),
  dip_id uuid not null references public.dipendenti(id) on delete cascade,
  data   date not null,
  creato timestamptz not null default now(),
  unique (dip_id, data)
);

-- Note sulle chiamate (errori di chiamata, promemoria)
create table if not exists public.note_chiamate (
  id     uuid primary key default gen_random_uuid(),
  dip_id uuid references public.dipendenti(id) on delete cascade,  -- vuoto = nota generale
  data   date not null,
  testo  text not null,
  creato timestamptz not null default now()
);
create index if not exists note_chiamate_data on public.note_chiamate (data desc);

-- Stesse regole delle altre tabelle: solo gli amministratori
alter table public.chiamate      enable row level security;
alter table public.note_chiamate enable row level security;
drop policy if exists admin_tutto on public.chiamate;
drop policy if exists admin_tutto on public.note_chiamate;
create policy admin_tutto on public.chiamate      for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy admin_tutto on public.note_chiamate for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
grant select, insert, update, delete on public.chiamate, public.note_chiamate to authenticated;
revoke all on public.chiamate, public.note_chiamate from anon;
