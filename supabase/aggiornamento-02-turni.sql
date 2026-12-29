-- =====================================================================
-- AGGIORNAMENTO 02 – Turni settimanali e coperti (colazioni / cene)
-- ---------------------------------------------------------------------
-- Da incollare UNA VOLTA nel SQL Editor del progetto Supabase di
-- Hotel Rosanna (Dashboard -> SQL Editor -> New query -> Run).
-- Si può rieseguire senza danni. Va eseguito dopo lo schema iniziale.
-- =====================================================================

-- Un dipendente si può inserire nei turni prima di avere il badge
alter table public.dipendenti alter column badge drop not null;

-- Orario previsto: una riga per dipendente e giorno, con due fasce
-- (es. primo = '7–12', secondo = '19–22'; vuote = riposo)
create table if not exists public.turni (
  dip_id  uuid not null references public.dipendenti(id) on delete cascade,
  data    date not null,
  primo   text not null default '',
  secondo text not null default '',
  primary key (dip_id, data)
);
create index if not exists turni_data on public.turni (data);

-- Coperti per giorno (colazioni e cene), con arrivi e partenze da Bedzzle
create table if not exists public.coperti (
  data      date primary key,
  colazioni int,
  cene      int,
  arrivi    int,
  casa      int,
  partenze  int,
  esportato text not null default ''   -- quando è stato stampato il report di Bedzzle
);

-- Stesse regole delle altre tabelle: solo gli amministratori
alter table public.turni   enable row level security;
alter table public.coperti enable row level security;
drop policy if exists admin_tutto on public.turni;
drop policy if exists admin_tutto on public.coperti;
create policy admin_tutto on public.turni   for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy admin_tutto on public.coperti for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
grant select, insert, update, delete on public.turni, public.coperti to authenticated;
revoke all on public.turni, public.coperti from anon;
