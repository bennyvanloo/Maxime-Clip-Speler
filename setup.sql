-- Plak dit hele bestand in Supabase: SQL Editor > New query > Run.
-- Verander eerst CHANGE-ME-CODE in jouw eigen toegangscode (onderaan, bij insert into settings).

create table if not exists public.clips (
  id bigint generated always as identity primary key,
  vid text not null unique check (vid ~ '^[A-Za-z0-9_-]{11}$'),
  title text not null check (char_length(title) between 1 and 120),
  created_at timestamptz not null default now()
);
create table if not exists public.settings (key text primary key, value text not null);

-- Niemand kan de tabellen direct lezen of schrijven; alleen via de functies hieronder.
alter table public.clips enable row level security;
alter table public.settings enable row level security;
revoke all on public.clips, public.settings from anon, authenticated;

create or replace function public.check_code(p_code text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_code is null or p_code <> (select value from settings where key = 'access_code') then
    raise exception 'Onjuiste toegangscode';
  end if;
end $$;

create or replace function public.list_clips(p_code text) returns table(id bigint, vid text, title text)
language plpgsql security definer set search_path = public as $$
begin
  perform check_code(p_code);
  return query select c.id, c.vid, c.title from clips c order by c.created_at, c.id;
end $$;

create or replace function public.add_clip(p_code text, p_vid text, p_title text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform check_code(p_code);
  insert into clips(vid, title) values (p_vid, left(trim(p_title), 120)) on conflict (vid) do nothing;
end $$;

create or replace function public.remove_clip(p_code text, p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform check_code(p_code);
  delete from clips where id = p_id;
end $$;

revoke all on function public.check_code(text) from public, anon, authenticated;
grant execute on function public.list_clips(text), public.add_clip(text,text,text), public.remove_clip(text,bigint) to anon, authenticated;

insert into settings(key, value) values ('access_code', 'CHANGE-ME-CODE')
  on conflict (key) do update set value = excluded.value;

