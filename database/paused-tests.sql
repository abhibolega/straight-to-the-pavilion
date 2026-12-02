-- Straight to the Pavilion: paused Test matches (run once in Supabase > SQL Editor)
-- Needs the accounts setup (supabase-setup.sql) to have been run first.
-- Like the accounts table, this one is locked: the game can only reach it through
-- the functions below, and each one checks the player's username and password hash.
-- A player only ever sees the paused matches they were part of.
-- Paused matches are deleted automatically 7 days after they were paused.

create table if not exists public.paused_tests (
  gid        text primary key,                 -- the match's id
  players    text[] not null,                  -- usernames who must come back
  meta       jsonb not null default '{}'::jsonb,  -- day, names (for the menu list)
  state      jsonb not null,                   -- the whole match: cards, hands, chat
  live_code  text,                             -- table code while someone is resuming it
  live_by    text,
  live_name  text,
  live_at    timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.paused_tests enable row level security;   -- no policies = no direct access

create or replace function public.sp_ok(p_username text, p_hash text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.players where username = lower(p_username) and hash = p_hash)
$$;

-- Save (or re-save) a paused match. Only someone in the match can save it.
create or replace function public.sp_pause_save(p_username text, p_hash text, p_gid text,
  p_players text[], p_meta jsonb, p_state jsonb)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if not public.sp_ok(p_username, p_hash) or not (lower(p_username) = any (p_players)) then
    return false;
  end if;
  insert into public.paused_tests (gid, players, meta, state, updated_at)
  values (left(p_gid, 20), p_players, coalesce(p_meta, '{}'::jsonb), p_state, now())
  on conflict (gid) do update
    set players = excluded.players, meta = excluded.meta, state = excluded.state,
        live_code = null, live_by = null, live_name = null, live_at = null, updated_at = now();
  return true;
end $$;

-- List my paused matches (and clear out any older than 7 days).
create or replace function public.sp_pause_list(p_username text, p_hash text)
returns jsonb language plpgsql security definer set search_path = public as $$
begin
  delete from public.paused_tests where updated_at < now() - interval '7 days';
  if not public.sp_ok(p_username, p_hash) then return '[]'::jsonb; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('gid', gid, 'meta', meta, 'live_code', live_code,
             'live_by', live_by, 'live_name', live_name, 'live_at', live_at, 'updated_at', updated_at)
           order by updated_at desc)
    from public.paused_tests
    where lower(p_username) = any (players)), '[]'::jsonb);
end $$;

-- Load a paused match's full state (only for players in it).
create or replace function public.sp_pause_load(p_username text, p_hash text, p_gid text)
returns jsonb language sql security definer set search_path = public as $$
  select state from public.paused_tests
  where gid = p_gid and lower(p_username) = any (players)
    and updated_at > now() - interval '7 days' and public.sp_ok(p_username, p_hash)
$$;

-- Start resuming: claim a table code so the others can join it.
-- If someone else already started resuming in the last 15 minutes, their code is
-- returned instead, so everyone ends up at the same table.
-- Passing a null code cancels a resume you started.
create or replace function public.sp_pause_live(p_username text, p_hash text, p_gid text,
  p_code text, p_name text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare r public.paused_tests;
begin
  if not public.sp_ok(p_username, p_hash) then return null; end if;
  select * into r from public.paused_tests
   where gid = p_gid and lower(p_username) = any (players)
     and updated_at > now() - interval '7 days' for update;
  if not found then return null; end if;
  if p_code is null then
    update public.paused_tests set live_code = null, live_by = null, live_name = null, live_at = null
     where gid = p_gid and live_by = lower(p_username);
    return jsonb_build_object('code', null);
  end if;
  if r.live_code is not null and r.live_at > now() - interval '15 minutes'
     and r.live_by <> lower(p_username) then
    return jsonb_build_object('code', r.live_code);
  end if;
  update public.paused_tests
     set live_code = upper(left(p_code, 4)), live_by = lower(p_username),
         live_name = left(coalesce(p_name, ''), 14), live_at = now()
   where gid = p_gid;
  return jsonb_build_object('code', upper(left(p_code, 4)));
end $$;

-- Everyone's back and the next day has started: remove the saved copy.
create or replace function public.sp_pause_done(p_username text, p_hash text, p_gid text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if not public.sp_ok(p_username, p_hash) then return false; end if;
  delete from public.paused_tests where gid = p_gid and lower(p_username) = any (players);
  return found;
end $$;

revoke all on function public.sp_ok(text,text),
  public.sp_pause_save(text,text,text,text[],jsonb,jsonb),
  public.sp_pause_list(text,text), public.sp_pause_load(text,text,text),
  public.sp_pause_live(text,text,text,text,text), public.sp_pause_done(text,text,text) from public;
grant execute on function
  public.sp_pause_save(text,text,text,text[],jsonb,jsonb),
  public.sp_pause_list(text,text), public.sp_pause_load(text,text,text),
  public.sp_pause_live(text,text,text,text,text), public.sp_pause_done(text,text,text) to anon;
