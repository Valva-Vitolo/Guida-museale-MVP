-- Guida Museale – aggiunte al database per il lato curatore
-- Da eseguire nell'SQL Editor di Supabase dopo schema.sql e seed.sql. Si può rieseguire senza danni.
--
-- Serve anche, dalla dashboard di Supabase:
--   1. Authentication → Users → Add user: creare l'utente del curatore (email e password);
--   2. Authentication → Sign In / Providers: disattivare "Allow new users to sign up".
-- Il punto 2 è importante: qui sotto ogni utente autenticato è un curatore, quindi con le
-- registrazioni aperte chiunque potrebbe crearsi un account e modificare le schede.

-- Stato della scheda. Le opere già presenti restano pubblicate, quelle nuove nascono in bozza.
alter table public.opere
  add column if not exists stato text not null default 'pubblicata'
  check (stato in ('bozza', 'pubblicata'));
alter table public.opere alter column stato set default 'bozza';

-- I visitatori (anon) non vedono le bozze né le loro traduzioni. Le regole sono "restrictive":
-- si sommano a quelle di schema.sql e valgono anche se quello script viene rieseguito.
drop policy if exists "anon non vede le bozze" on public.opere;
create policy "anon non vede le bozze"
  on public.opere as restrictive for select to anon using (stato = 'pubblicata');

drop policy if exists "anon non vede le traduzioni delle bozze" on public.traduzioni_schede;
create policy "anon non vede le traduzioni delle bozze"
  on public.traduzioni_schede as restrictive for select to anon
  using (exists (select 1 from public.opere o where o.id = opera_id and o.stato = 'pubblicata'));

-- Accesso del curatore (ruolo authenticated). Non può eliminare le opere: le riporta in bozza.
grant select, insert, update on public.opere             to authenticated;
grant select, insert         on public.traduzioni_schede to authenticated;
grant select, insert         on public.domande           to authenticated;

drop policy if exists "curatore legge le opere" on public.opere;
create policy "curatore legge le opere"
  on public.opere for select to authenticated using (true);

drop policy if exists "curatore crea le opere" on public.opere;
create policy "curatore crea le opere"
  on public.opere for insert to authenticated with check (true);

drop policy if exists "curatore modifica le opere" on public.opere;
create policy "curatore modifica le opere"
  on public.opere for update to authenticated using (true) with check (true);

drop policy if exists "curatore legge le domande" on public.domande;
create policy "curatore legge le domande"
  on public.domande for select to authenticated using (true);

-- Con l'accesso fatto, il curatore può usare anche il lato visitatore (traduzioni e chat).
drop policy if exists "curatore legge le traduzioni" on public.traduzioni_schede;
create policy "curatore legge le traduzioni"
  on public.traduzioni_schede for select to authenticated using (true);

drop policy if exists "curatore salva le traduzioni" on public.traduzioni_schede;
create policy "curatore salva le traduzioni"
  on public.traduzioni_schede for insert to authenticated with check (true);

drop policy if exists "curatore salva le domande" on public.domande;
create policy "curatore salva le domande"
  on public.domande for insert to authenticated with check (true);

-- Se cambia il titolo o il testo in italiano, le traduzioni salvate non valgono più: si
-- cancellano e l'LLM le rifà alla prima visita. Sta nel database, così vale anche per le
-- modifiche fatte dalla dashboard di Supabase.
create or replace function public.elimina_traduzioni_superate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.traduzioni_schede where opera_id = new.id;
  return new;
end;
$$;
revoke execute on function public.elimina_traduzioni_superate() from public, anon, authenticated;

drop trigger if exists opere_elimina_traduzioni on public.opere;
create trigger opere_elimina_traduzioni
  after update of titolo, testo on public.opere
  for each row
  when (old.titolo is distinct from new.titolo or old.testo is distinct from new.testo)
  execute function public.elimina_traduzioni_superate();
