-- The owner's admin: coupons, gifts to a wedding, and full data views.
-- A grant is a small JSON of what a wedding receives for free:
--   {"pass": true}            the full package (kept forever, no shot limit, +10 GB)
--   {"keep": true}            kept forever
--   {"unlimited": true}       no shot limit
--   {"units": 40}             more shots (when the wedding has a shot limit)
--   {"gb": 5}                 more space
--   {"days": 30}              the free album is kept longer
-- Any combination works. Coupons carry a grant; the owner can also give one directly to a wedding.
create table if not exists public.coupons (
  id         uuid primary key default gen_random_uuid(),
  code       text not null unique,
  grant_what jsonb not null,
  max_uses   int,                       -- null = no limit
  uses       int not null default 0,
  expires_at timestamptz,
  active     boolean not null default true,
  note       text not null default '',
  created_at timestamptz not null default now()
);
alter table public.coupons enable row level security;
revoke all on public.coupons from anon, authenticated;

create table if not exists public.grants (
  id         uuid primary key default gen_random_uuid(),
  wedding_id uuid not null references public.weddings on delete cascade,
  coupon_id  uuid references public.coupons on delete set null,
  member_id  uuid references public.members on delete set null,
  source     text not null check (source in ('coupon', 'admin')),
  grant_what jsonb not null,
  note       text not null default '',
  created_at timestamptz not null default now(),
  unique (coupon_id, wedding_id)
);
create index if not exists grants_wedding on public.grants (wedding_id);
alter table public.grants enable row level security;
revoke all on public.grants from anon, authenticated;

create table if not exists public.admin_log (
  id     bigint generated always as identity primary key,
  at     timestamptz not null default now(),
  action text not null,
  detail jsonb
);
alter table public.admin_log enable row level security;
revoke all on public.admin_log from anon, authenticated;

-- keeps only the known keys, within sane bounds
create or replace function public._grant_clean(g jsonb) returns jsonb
language sql immutable as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'pass', case when (g->>'pass')::boolean then true end,
    'keep', case when (g->>'keep')::boolean then true end,
    'unlimited', case when (g->>'unlimited')::boolean then true end,
    'units', case when coalesce((g->>'units')::int, 0) > 0 then least((g->>'units')::int, 100000) end,
    'gb', case when coalesce((g->>'gb')::int, 0) > 0 then least((g->>'gb')::int, 200) end,
    'days', case when coalesce((g->>'days')::int, 0) > 0 then least((g->>'days')::int, 3650) end))
$$;

create or replace function public._grant_apply(p_wid uuid, g jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare pass boolean := coalesce((g->>'pass')::boolean, false);
begin
  update weddings set
    keep_forever = keep_forever or pass or coalesce((g->>'keep')::boolean, false),
    units_quota = case when pass or coalesce((g->>'unlimited')::boolean, false) or units_quota is null then null
                       else units_quota + coalesce((g->>'units')::int, 0) end,
    extra_bytes = extra_bytes + (case when pass then 10737418240 else 0 end) + coalesce((g->>'gb')::bigint, 0) * 1073741824,
    keep_days = keep_days + coalesce((g->>'days')::int, 0),
    version = version + 1
  where id = p_wid;
end $$;
revoke execute on function public._grant_apply(uuid, jsonb) from public, anon, authenticated;

create or replace function public._grant_text(g jsonb) returns text
language sql immutable as $$
  select case when (g->>'pass')::boolean then 'החבילה המלאה: צילומים בלי הגבלה, והאלבום נשמר לתמיד'
    else coalesce(nullif(concat_ws(', ',
      case when (g->>'keep')::boolean then 'האלבום נשמר לתמיד' end,
      case when (g->>'unlimited')::boolean then 'צילומים בלי הגבלה' end,
      case when g ? 'units' then 'עוד ' || (g->>'units') || ' צילומים' end,
      case when g ? 'gb' then 'עוד ' || (g->>'gb') || 'GB' end,
      case when g ? 'days' then 'האלבום נשמר עוד ' || (g->>'days') || ' ימים' end), ''), 'מתנה') end
$$;

-- anyone in the wedding can redeem a coupon, once per wedding. Failures are returned (not raised) so wrong guesses are counted.
create or replace function public.redeem_coupon(p_token uuid, p_code text) returns json
language plpgsql security definer set search_path = public as $$
declare m members; w weddings; c coupons; v_code text := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
begin
  m := _member(p_token);
  if not _rate_ok('coupon', 8, interval '15 minutes', 400) then return json_build_object('error', 'too_many'); end if;
  select * into c from coupons where coupons.code = v_code for update;
  if not found or length(v_code) < 4 then
    insert into rate_hits (kind, ip) values ('coupon', _client_ip());
    return json_build_object('error', 'bad_coupon');
  end if;
  if not c.active or (c.expires_at is not null and c.expires_at < now()) or (c.max_uses is not null and c.uses >= c.max_uses) then
    return json_build_object('error', 'coupon_over');
  end if;
  if exists (select 1 from grants g where g.coupon_id = c.id and g.wedding_id = m.wedding_id) then
    return json_build_object('error', 'coupon_used');
  end if;
  insert into grants (wedding_id, coupon_id, member_id, source, grant_what, note) values (m.wedding_id, c.id, m.id, 'coupon', c.grant_what, c.code);
  update coupons set uses = uses + 1 where id = c.id;
  perform _grant_apply(m.wedding_id, c.grant_what);
  perform _notify(_recips(m.wedding_id, '{groom,bride,guest}', '{couple,escort,guest}', null, m.id),
    'החתונה קיבלה מתנה 💛', m.name || ' הפעיל/ה קופון: ' || _grant_text(c.grant_what), '#plan', 'plan');
  select * into w from weddings where id = m.wedding_id;
  return json_build_object('ok', true, 'text', _grant_text(c.grant_what), 'plan', _plan(w));
end $$;
revoke execute on function public.redeem_coupon(uuid, text) from public;
grant execute on function public.redeem_coupon(uuid, text) to anon, authenticated;

-- ===== owner only (service role, behind the monitor key) =====
create or replace function public.admin_coupon_save(p_code text, p_grant jsonb, p_max int, p_expires timestamptz, p_note text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare v_code text := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g')); g jsonb := _grant_clean(p_grant); c coupons;
begin
  if g = '{}'::jsonb then raise exception 'empty_grant' using errcode = 'P0001'; end if;
  if v_code = '' then
    loop
      v_code := upper(translate(encode(gen_random_bytes(5), 'base64'), '+/=0O1Il', 'XYZ23456'));
      v_code := left(regexp_replace(v_code, '[^A-Z0-9]', '', 'g'), 8);
      exit when length(v_code) >= 6 and not exists (select 1 from coupons where coupons.code = v_code);
    end loop;
  end if;
  if length(v_code) < 4 or length(v_code) > 24 then raise exception 'bad_code' using errcode = 'P0001'; end if;
  if exists (select 1 from coupons where coupons.code = v_code) then raise exception 'code_exists' using errcode = 'P0001'; end if;
  insert into coupons (code, grant_what, max_uses, expires_at, note)
  values (v_code, g, case when p_max > 0 then p_max end, p_expires, left(coalesce(p_note, ''), 200)) returning * into c;
  insert into admin_log (action, detail) values ('coupon_create', to_jsonb(c));
  return to_json(c);
end $$;

create or replace function public.admin_coupon_set(p_id uuid, p_active boolean) returns json
language plpgsql security definer set search_path = public as $$
declare c coupons;
begin
  update coupons set active = p_active where id = p_id returning * into c;
  if not found then raise exception 'not_found' using errcode = 'P0001'; end if;
  insert into admin_log (action, detail) values ('coupon_set', jsonb_build_object('code', c.code, 'active', p_active));
  return to_json(c);
end $$;

create or replace function public.admin_coupons() returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(x order by x.created_at desc), '[]'::json) from (
    select c.*, _grant_text(c.grant_what) as text,
           coalesce((select json_agg(json_build_object('wedding', w.groom || ' ו' || w.bride, 'at', g.created_at, 'by', coalesce(mm.name, '')) order by g.created_at desc)
                       from grants g join weddings w on w.id = g.wedding_id left join members mm on mm.id = g.member_id where g.coupon_id = c.id), '[]'::json) as redeemed
      from coupons c) x
$$;

-- a gift from the owner to one wedding
create or replace function public.admin_grant(p_wedding uuid, p_grant jsonb, p_note text, p_notify boolean) returns json
language plpgsql security definer set search_path = public as $$
declare g jsonb := _grant_clean(p_grant); w weddings;
begin
  if g = '{}'::jsonb then raise exception 'empty_grant' using errcode = 'P0001'; end if;
  select * into w from weddings where id = p_wedding;
  if not found then raise exception 'not_found' using errcode = 'P0001'; end if;
  insert into grants (wedding_id, source, grant_what, note) values (p_wedding, 'admin', g, left(coalesce(p_note, ''), 200));
  perform _grant_apply(p_wedding, g);
  insert into admin_log (action, detail) values ('grant', jsonb_build_object('wedding', p_wedding, 'names', w.groom || ' ו' || w.bride, 'grant', g, 'note', p_note));
  if p_notify then
    perform _notify(_recips(p_wedding, '{groom,bride,guest}', '{couple,escort,guest}', null, null),
      'מתנה מאיתנו 💛', _grant_text(g) || '. מזל טוב!', '#plan', 'plan');
  end if;
  select * into w from weddings where id = p_wedding;
  return _plan(w);
end $$;

create or replace function public.admin_weddings(p_q text, p_tests boolean) returns json
language sql stable security definer set search_path = public, storage as $$
  with sz as (select split_part(name, '/', 1) as wid, sum((metadata->>'size')::bigint) as bytes from storage.objects where bucket_id = 'photos' group by 1)
  select coalesce(json_agg(x order by x.created_at desc), '[]'::json) from (
    select w.id, w.groom, w.bride, w.wdate, w.created_at, w.venue, w.venue_city,
           w.keep_forever, w.protected, w.units_quota, w.extra_bytes, w.keep_days, w.archived_at is not null as archived,
           (w.revealed_at is not null or w.reveal_at <= now()) as revealed,
           coalesce(sz.bytes, 0) as bytes,
           (select count(*) from members m where m.wedding_id = w.id and m.deleted_at is null and m.left_at is null) as members,
           (select count(*) from members m where m.wedding_id = w.id and m.deleted_at is null and m.left_at is null and m.team = 'guest') as guests,
           (select count(*) from photos p where p.wedding_id = w.id and p.deleted_at is null) as photos,
           (select coalesce(sum(p.units), 0) from photos p where p.wedding_id = w.id and p.deleted_at is null and p.purged_at is null) as units,
           (select max(p.created_at) from photos p where p.wedding_id = w.id) as last_photo,
           (select count(*) from purchases pu where pu.wedding_id = w.id) as purchases,
           (select count(*) from grants g where g.wedding_id = w.id) as grants
      from weddings w left join sz on sz.wid = w.id::text
     where (p_tests or w.groom <> '__selftest__')
       and (coalesce(p_q, '') = '' or w.groom ilike '%' || p_q || '%' or w.bride ilike '%' || p_q || '%' or w.venue ilike '%' || p_q || '%'
            or upper(p_q) in (w.code_groom, w.code_bride, w.code_guest))
     order by w.created_at desc limit 300) x
$$;

create or replace function public.admin_wedding(p_id uuid) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'wedding', json_build_object('id', w.id, 'groom', w.groom, 'bride', w.bride, 'date', w.wdate, 'created_at', w.created_at, 'venue', w.venue, 'venue_city', w.venue_city,
      'reveal_at', w.reveal_at, 'revealed_at', w.revealed_at, 'code_groom', w.code_groom, 'code_bride', w.code_bride, 'code_guest', w.code_guest,
      'protected', w.protected, 'guest_units', w.guest_units, 'share_until', w.share_until, 'has_cover', w.cover_path is not null),
    'plan', _plan(w),
    'members', coalesce((select json_agg(json_build_object('name', m.name, 'team', m.team, 'role', m.role, 'joined', m.created_at,
                 'left', m.left_at is not null, 'deleted', m.deleted_at is not null,
                 'photos', (select count(*) from photos p where p.member_id = m.id and p.deleted_at is null),
                 'push', exists (select 1 from push_subs s where s.member_id = m.id)) order by m.created_at) from members m where m.wedding_id = w.id), '[]'::json),
    'photos', (select json_build_object('total', count(*) filter (where deleted_at is null), 'videos', count(*) filter (where deleted_at is null and kind = 'video'),
                 'deleted', count(*) filter (where deleted_at is not null), 'hidden', count(*) filter (where hidden_at is not null),
                 'archived', count(*) filter (where archived_at is not null),
                 'by_team', (select json_object_agg(team, n) from (select team, count(*) n from photos where wedding_id = w.id and deleted_at is null group by team) t),
                 'by_vis', (select json_object_agg(vis, n) from (select vis, count(*) n from photos where wedding_id = w.id and deleted_at is null group by vis) t),
                 'first', min(created_at), 'last', max(created_at)) from photos where wedding_id = w.id),
    'counts', json_build_object(
      'teasers', (select count(*) from teasers t where t.wedding_id = w.id), 'letters', (select count(*) from letters l where l.wedding_id = w.id),
      'sched', (select count(*) from sched s where s.wedding_id = w.id and not s.deleted), 'tasks', (select count(*) from tasks k where k.wedding_id = w.id and not k.deleted),
      'tasks_done', (select count(*) from tasks k where k.wedding_id = w.id and not k.deleted and k.done), 'hearts', (select count(*) from hearts h where h.wedding_id = w.id),
      'ai_calls', (select count(*) from ai_log a where a.wedding_id = w.id), 'reports', (select count(*) from reports r where r.wedding_id = w.id)),
    'purchases', coalesce((select json_agg(json_build_object('at', pu.created_at, 'product', pu.product, 'provider', pu.provider, 'by', coalesce(mm.name, ''),
                   'env', pu.raw->>'environment', 'price', pu.raw->>'price', 'currency', pu.raw->>'currency') order by pu.created_at desc)
                   from purchases pu left join members mm on mm.id = pu.member_id where pu.wedding_id = w.id), '[]'::json),
    'grants', coalesce((select json_agg(json_build_object('at', g.created_at, 'source', g.source, 'text', _grant_text(g.grant_what), 'note', g.note, 'by', coalesce(mm.name, '')) order by g.created_at desc)
                from grants g left join members mm on mm.id = g.member_id where g.wedding_id = w.id), '[]'::json))
  from weddings w where w.id = p_id
$$;

create or replace function public.admin_log_recent() returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(x), '[]'::json) from (select at, action, detail from admin_log order by at desc limit 50) x
$$;

do $$ declare f text; begin
  foreach f in array array['admin_coupon_save(text, jsonb, int, timestamptz, text)', 'admin_coupon_set(uuid, boolean)', 'admin_coupons()',
    'admin_grant(uuid, jsonb, text, boolean)', 'admin_weddings(text, boolean)', 'admin_wedding(uuid)', 'admin_log_recent()'] loop
    execute format('revoke execute on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end $$;
revoke execute on function public._grant_clean(jsonb), public._grant_text(jsonb) from public, anon, authenticated;
