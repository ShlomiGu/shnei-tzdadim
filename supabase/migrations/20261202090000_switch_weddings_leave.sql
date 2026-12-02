-- Several weddings on one device, and leaving a wedding without counting twice.
-- Before: "logout" only forgot the token on the phone, and joining again added a new member, so the same person
-- showed up several times in the member count (e.g. five "שלומי" in one wedding).
-- Now:
--   - leave_wedding: the member is marked as left (left_at), their token stops working, their device gets no pushes.
--     Their photos stay, with their name.
--   - get_state lists members with a 'left' flag; the app counts only people still in, once per name.
--   - existing duplicates: an older same-name member of the same side with no photos and no device is marked as left.
alter table public.members add column if not exists left_at timestamptz;

-- get_state: add the 'left' flag to every member (the only change)
do $$
declare d text;
begin
  d := pg_get_functiondef('public.get_state(uuid)'::regprocedure);
  if position('''left''' in d) = 0 then
    d := replace(d, $r$'role', x.role, 'name', x.name) order by x.created_at)$r$,
                    $r$'role', x.role, 'name', x.name, 'left', x.left_at is not null) order by x.created_at)$r$);
    if position('''left''' in d) = 0 then raise exception 'get_state: members clause not found'; end if;
    execute d;
  end if;
end $$;

create or replace function public.leave_wedding(p_token uuid) returns void
language plpgsql security definer set search_path = public as $$
declare m members;
begin
  m := _member(p_token);
  update members set left_at = now(), token = gen_random_uuid() where id = m.id;
  delete from push_subs where member_id = m.id;
end $$;
revoke execute on function public.leave_wedding(uuid) from public;
grant execute on function public.leave_wedding(uuid) to anon, authenticated;

-- pushes never go to people who left
create or replace function public._recips(p_wedding uuid, p_teams text[], p_roles text[], p_cat text, p_author uuid default null)
returns uuid[] language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(m.id), '{}') from members m
   where m.wedding_id = p_wedding and m.deleted_at is null and m.left_at is null and m.team = any (p_teams) and m.role = any (p_roles)
     and _want(m.notify, p_cat)
     and (p_author is null or (m.id <> p_author and not exists (select 1 from blocks b where b.blocker_id = m.id and b.blocked_id = p_author and b.active)))
$$;

-- old duplicates: same wedding, side and name; no photos, no device for pushes, and a newer one exists
update public.members m set left_at = now()
 where m.left_at is null and m.deleted_at is null
   and not exists (select 1 from photos p where p.member_id = m.id)
   and not exists (select 1 from push_subs s where s.member_id = m.id)
   and exists (select 1 from members n where n.wedding_id = m.wedding_id and n.team = m.team and n.deleted_at is null
                and lower(trim(n.name)) = lower(trim(m.name)) and n.id <> m.id and n.created_at > m.created_at);
