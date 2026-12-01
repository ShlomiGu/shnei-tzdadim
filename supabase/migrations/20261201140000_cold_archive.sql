-- Cold storage for albums kept forever: a year after the wedding, the originals move from Supabase Storage
-- to a cheap object store (Backblaze B2, S3 API). The small copies stay in Supabase.
-- A moved photo's path becomes 'c/<old path>'; the app loads it through the cold function, which redirects
-- to a short-lived signed link. The purge function also deletes 'c/' files from B2 when an account is deleted.
alter table public.photos add column if not exists cold_at timestamptz;

-- originals that are due: weddings kept forever (or protected), a year after the date, still in Supabase,
-- and not a file anything else points at (a thumbnail, the couple photo, the share card)
create or replace function public.cold_tick(p_limit int default 40) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', x.id, 'path', x.path)), '[]'::json) from (
    select p.id, p.path from photos p join weddings w on w.id = p.wedding_id
     where (w.keep_forever or w.protected) and w.archived_at is null
       and w.wdate + 365 <= (now() at time zone 'Asia/Jerusalem')::date
       and p.cold_at is null and p.archived_at is null and p.purged_at is null and p.deleted_at is null
       and p.path <> p.thumb_path and p.path not like 'c/%'
       and not exists (select 1 from photos q where q.thumb_path = p.path)
       and p.path not in (coalesce(w.cover_path, ''), coalesce(w.cover_thumb, ''), coalesce(w.share_path, ''))
     order by p.created_at
     limit p_limit) x
$$;
revoke execute on function public.cold_tick(int) from public, anon, authenticated;
grant execute on function public.cold_tick(int) to service_role;

-- after the copy in B2 was verified
create or replace function public.cold_done(p_ids uuid[]) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update photos set path = 'c/' || path, cold_at = now()
   where id = any (coalesce(p_ids, '{}')) and cold_at is null and path not like 'c/%';
  get diagnostics n = row_count;
  -- the apps reload the state and get the new paths
  update weddings set version = version + 1 where id in (select wedding_id from photos where id = any (coalesce(p_ids, '{}')));
  return n;
end $$;
revoke execute on function public.cold_done(uuid[]) from public, anon, authenticated;
grant execute on function public.cold_done(uuid[]) to service_role;
