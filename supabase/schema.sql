-- Guida Museale – schema del database (MVP lato visitatore)
-- Da eseguire una volta nell'SQL Editor di Supabase, prima di seed.sql.

-- Opere del museo, con la scheda scritta in italiano.
create table if not exists public.opere (
  id           bigint generated always as identity primary key,
  codice       text not null unique,          -- codice scritto accanto all'opera e nel QR, es. '001'
  titolo       text not null,
  autore       text not null,
  anno         text,                           -- testo libero: '1889', 'ca. 1665', '1503–1519'
  immagine_url text,
  testo        text not null                   -- scheda in italiano
);

-- Traduzioni delle schede, create dall'LLM la prima volta che servono.
create table if not exists public.traduzioni_schede (
  id        bigint generated always as identity primary key,
  opera_id  bigint not null references public.opere(id) on delete cascade,
  lingua    text not null check (lingua in ('en', 'fr', 'de', 'es')),
  titolo    text not null,
  testo     text not null,
  creato_il timestamptz not null default now(),
  unique (opera_id, lingua)
);

-- Domande dei visitatori con la risposta ricevuta (serviranno alla dashboard dei curatori).
create table if not exists public.domande (
  id        bigint generated always as identity primary key,
  opera_id  bigint not null references public.opere(id) on delete cascade,
  domanda   text not null,
  risposta  text not null,
  creato_il timestamptz not null default now()
);

-- Accesso dall'app senza login (ruolo anon).
alter table public.opere             enable row level security;
alter table public.traduzioni_schede enable row level security;
alter table public.domande           enable row level security;

grant select         on public.opere             to anon;
grant select, insert on public.traduzioni_schede to anon;
grant insert         on public.domande           to anon;

drop policy if exists "anon legge le opere" on public.opere;
create policy "anon legge le opere"
  on public.opere for select to anon using (true);

drop policy if exists "anon legge le traduzioni" on public.traduzioni_schede;
create policy "anon legge le traduzioni"
  on public.traduzioni_schede for select to anon using (true);

drop policy if exists "anon salva le traduzioni" on public.traduzioni_schede;
create policy "anon salva le traduzioni"
  on public.traduzioni_schede for insert to anon with check (true);

drop policy if exists "anon salva le domande" on public.domande;
create policy "anon salva le domande"
  on public.domande for insert to anon with check (true);
