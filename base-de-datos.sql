-- Pégalo en Supabase > SQL Editor y pulsa Run
create table public.niveles (id text primary key, data jsonb not null default '{}');
alter table public.niveles enable row level security;
grant select, insert, update, delete on public.niveles to authenticated;
create table public.challenges (id text primary key, data jsonb not null default '{}');
alter table public.challenges enable row level security;
grant select, insert, update, delete on public.challenges to authenticated;
create table public.config (id text primary key, data jsonb not null default '{}');
alter table public.config enable row level security;
grant select, insert, update, delete on public.config to authenticated;
create table public.perfiles (id text primary key, data jsonb not null default '{}');
alter table public.perfiles enable row level security;
grant select, insert, update, delete on public.perfiles to authenticated;
create table public.contactos (id text primary key, data jsonb not null default '{}');
alter table public.contactos enable row level security;
grant select, insert, update, delete on public.contactos to authenticated;
create table public.miembros (id text primary key, data jsonb not null default '{}');
alter table public.miembros enable row level security;
grant select, insert, update, delete on public.miembros to authenticated;
create table public.admins (id text primary key, data jsonb not null default '{}');
alter table public.admins enable row level security;
grant select, insert, update, delete on public.admins to authenticated;
grant select on public.niveles, public.challenges, public.config, public.perfiles to anon;

create function public.es_admin() returns boolean language sql stable security definer set search_path = '' as
$$ select exists(select 1 from public.admins where id = auth.uid()::text) $$;
create function public.es_miembro() returns boolean language sql stable security definer set search_path = '' as
$$ select public.es_admin() or exists(select 1 from public.miembros where id = auth.uid()::text and data->>'ok' = 'true') $$;
create policy ver on public.niveles for select using (true);
create policy ver on public.challenges for select using (true);
create policy ver on public.config for select using (true);
create policy ver on public.perfiles for select using (true);
create policy admin on public.niveles for all using (public.es_admin()) with check (public.es_admin());
create policy admin on public.challenges for all using (public.es_admin()) with check (public.es_admin());
create policy admin on public.config for all using (public.es_admin()) with check (public.es_admin());
create policy propio on public.perfiles for all using (id = auth.uid()::text and public.es_miembro()) with check (id = auth.uid()::text and public.es_miembro());
create policy ver on public.contactos for select using (id = auth.uid()::text or public.es_admin());
create policy propio on public.contactos for all using (id = auth.uid()::text and public.es_miembro()) with check (id = auth.uid()::text and public.es_miembro());
create policy ver on public.miembros for select using (id = auth.uid()::text or public.es_admin());
create policy pedir on public.miembros for insert with check (id = auth.uid()::text and data->>'ok' = 'false' and data->>'correo' = auth.jwt()->>'email');
create policy admin on public.miembros for all using (public.es_admin()) with check (public.es_admin());
create policy ver on public.admins for select using (id = auth.uid()::text);
create table public.pasados (id text primary key, data jsonb not null default '{}');
alter table public.pasados enable row level security;
grant select, insert, update, delete on public.pasados to authenticated;
grant select on public.pasados to anon;
create policy ver on public.pasados for select using (true);
create policy admin on public.pasados for all using (public.es_admin()) with check (public.es_admin());
create or replace function public.es_owner() returns boolean language sql stable security definer set search_path = '' as
$$ select exists(select 1 from public.admins where id = auth.uid()::text and data->>'rol' = 'owner') $$;
create or replace function public.es_miembro() returns boolean language sql stable security definer set search_path = '' as
$$ select public.es_admin() or exists(select 1 from public.miembros where id = auth.uid()::text and data->>'ok' = 'true' and coalesce(data->>'ban','false') <> 'true') $$;

create policy equipo on public.admins for select using (public.es_admin());
create policy owner_mods on public.admins for all using (public.es_owner() and data->>'rol' = 'mod') with check (public.es_owner() and data->>'rol' = 'mod');
drop policy admin on public.miembros;
create policy admin on public.miembros for all
 using (public.es_owner() or (public.es_admin() and not exists(select 1 from public.admins a where a.id = miembros.id)))
 with check (public.es_owner() or (public.es_admin() and not exists(select 1 from public.admins a where a.id = miembros.id)));

create table public.chat (id bigint generated always as identity primary key, uid text not null default '', nombre text not null default '', texto text not null check (char_length(texto) between 1 and 300), creado timestamptz not null default now());
alter table public.chat enable row level security;
grant select, insert, delete on public.chat to authenticated;
create policy ver on public.chat for select using (public.es_miembro());
create policy escribir on public.chat for insert with check (public.es_miembro() and uid = auth.uid()::text);
create policy borrar on public.chat for delete using (public.es_admin());

-- Máximo 5 mensajes en 10 segundos
create function public.chat_antes() returns trigger language plpgsql security definer set search_path = '' as $$
begin
 new.uid := auth.uid()::text;
 new.creado := now();
 new.nombre := coalesce((select nullif(data->>'nick','') from public.perfiles where id = new.uid), (select data->>'nombre' from public.miembros where id = new.uid), 'Jugador');
 perform pg_advisory_xact_lock(hashtext(new.uid));
 if (select count(*) from public.chat where uid = new.uid and creado > now() - interval '10 seconds') >= 5 then
  raise exception 'Espera un poco: máximo 5 mensajes en 10 segundos';
 end if;
 return new;
end $$;
create trigger limite before insert on public.chat for each row execute function public.chat_antes();
