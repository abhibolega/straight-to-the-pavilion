-- Straight to the Pavilion: change password and delete account (run once in Supabase > SQL Editor)
-- Needs supabase-setup.sql to have been run first. Safe to run again.
-- Forgotten passwords use What the Fish!'s reset codes, which are already set up in this project:
--     select wtf_reset_code('their_username');
-- Send the code to the player. They tap "Forgot password?" on the LOG IN page and choose a new password.

-- Change password: only works with the current password.
create or replace function public.sp_passwd(p_username text, p_hash text, p_salt text, p_new text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if coalesce(p_salt, '') !~ '^[0-9a-f]{16,64}$' or coalesce(p_new, '') !~ '^[0-9a-f]{64}$' then
    return false;
  end if;
  update public.players set salt = p_salt, hash = p_new
   where username = lower(p_username) and hash = p_hash;
  return found;
end $$;

-- Delete account: only works with the password. Removes the player everywhere,
-- including What the Fish! progress (those tables delete along with the player)
-- and any paused Test match they were part of.
create or replace function public.sp_delete(p_username text, p_hash text)
returns boolean language plpgsql security definer set search_path = public as $$
declare u text := lower(p_username);
begin
  if not exists (select 1 from public.players where username = u and hash = p_hash) then
    return false;
  end if;
  if to_regclass('public.paused_tests') is not null then
    execute 'delete from public.paused_tests where $1 = any(players)' using u;
  end if;
  delete from public.players where username = u;
  return true;
end $$;

revoke all on function public.sp_passwd(text,text,text,text), public.sp_delete(text,text) from public, anon, authenticated;
grant execute on function public.sp_passwd(text,text,text,text), public.sp_delete(text,text) to anon;

select 'Account tools are ready' as result;
