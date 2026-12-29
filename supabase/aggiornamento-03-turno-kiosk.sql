-- =====================================================================
-- AGGIORNAMENTO 03 – Il kiosk mostra il turno di domani
-- ---------------------------------------------------------------------
-- Da incollare UNA VOLTA nel SQL Editor del progetto Supabase di
-- Hotel Rosanna (Dashboard -> SQL Editor -> New query -> Run).
-- Si può rieseguire senza danni. Va eseguito dopo l'aggiornamento 02.
--
-- Il kiosk non può leggere le tabelle: chiama solo questa funzione, che
-- con il codice segreto del kiosk e un badge restituisce il turno di
-- domani di QUELLA persona. La funzione timbra() non viene toccata.
-- =====================================================================

create or replace function public.turno_domani(p_token text, p_codice text)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_dip     uuid;
  -- fino alle 4 di notte "domani" è ancora il giorno che sta per iniziare
  v_data    date := ((now() at time zone 'Europe/Rome') - interval '4 hours')::date + 1;
  v_lunedi  date;
  v_primo   text;
  v_secondo text;
  v_codice  text := upper(regexp_replace(coalesce(p_codice, ''), '\s', '', 'g'));
begin
  if p_token is null or p_token is distinct from (select kiosk_token from public.impostazioni where id = 1) then
    return null;
  end if;
  select id into v_dip from public.dipendenti where badge = v_codice and attivo;
  if v_dip is null then return null; end if;

  -- Chi non ha nessun turno scritto in quella settimana (orario standard) non vede nulla
  v_lunedi := date_trunc('week', v_data)::date;
  if not exists (select 1 from public.turni
                  where dip_id = v_dip and data between v_lunedi and v_lunedi + 6
                    and (primo <> '' or secondo <> '')) then
    return null;
  end if;

  select primo, secondo into v_primo, v_secondo from public.turni where dip_id = v_dip and data = v_data;

  -- La malattia è un dato sanitario: non va mostrata su uno schermo condiviso
  if lower(coalesce(v_primo, '')) in ('m', 'mal', 'malattia') or lower(coalesce(v_secondo, '')) in ('m', 'mal', 'malattia') then
    return jsonb_build_object('data', v_data, 'riservato', true);
  end if;

  return jsonb_build_object('data', v_data, 'primo', coalesce(v_primo, ''), 'secondo', coalesce(v_secondo, ''));
end;
$$;

revoke all on function public.turno_domani(text, text) from public;
grant execute on function public.turno_domani(text, text) to anon, authenticated;
