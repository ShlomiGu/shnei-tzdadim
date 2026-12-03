-- More owner tools for admin.html: set a wedding's plan by hand, send a wedding a message, and 30 days of activity.
create or replace function public.admin_plan_set(p_wedding uuid, p jsonb) returns json
language plpgsql security definer set search_path = public as $$
declare w weddings; b weddings;
begin
  select * into b from weddings where id = p_wedding for update;
  if not found then raise exception 'not_found' using errcode = 'P0001'; end if;
  update weddings set
    keep_forever = coalesce((p->>'keep')::boolean, keep_forever),
    units_quota = case when (p->>'unlimited')::boolean then null
                       when p ? 'units_quota' then greatest(0, least((p->>'units_quota')::int, 100000))
                       else units_quota end,
    extra_bytes = case when p ? 'extra_gb' then greatest(0, least((p->>'extra_gb')::numeric, 500)) * 1073741824 else extra_bytes end,
    keep_days = case when p ? 'keep_days' then greatest(1, least((p->>'keep_days')::int, 3650)) else keep_days end,
    guest_units = case when p ? 'guest_units' then greatest(0, least((p->>'guest_units')::int, 10000)) else guest_units end,
    version = version + 1
  where id = p_wedding returning * into w;
  insert into admin_log (action, detail) values ('plan_set', jsonb_build_object('wedding', p_wedding, 'names', w.groom || ' ו' || w.bride, 'set', p,
    'before', jsonb_build_object('keep', b.keep_forever, 'units_quota', b.units_quota, 'extra_bytes', b.extra_bytes, 'keep_days', b.keep_days, 'guest_units', b.guest_units)));
  return _plan(w);
end $$;

create or replace function public.admin_notify(p_wedding uuid, p_title text, p_body text) returns json
language plpgsql security definer set search_path = public as $$
declare w weddings; r uuid[];
begin
  select * into w from weddings where id = p_wedding;
  if not found then raise exception 'not_found' using errcode = 'P0001'; end if;
  if coalesce(trim(p_title), '') = '' then raise exception 'empty' using errcode = 'P0001'; end if;
  r := _recips(p_wedding, '{groom,bride,guest}', '{couple,escort,guest}', null, null);
  perform _notify(r, left(trim(p_title), 80), left(coalesce(trim(p_body), ''), 200), '#home', 'owner');
  insert into admin_log (action, detail) values ('notify', jsonb_build_object('wedding', p_wedding, 'names', w.groom || ' ו' || w.bride, 'title', p_title, 'body', p_body, 'people', cardinality(r)));
  return json_build_object('people', cardinality(r),
    'devices', (select count(*) from push_subs s where s.member_id = any (r)));
end $$;

create or replace function public.admin_trends() returns json
language sql stable security definer set search_path = public as $$
  with d as (select generate_series((now() at time zone 'Asia/Jerusalem')::date - 29, (now() at time zone 'Asia/Jerusalem')::date, interval '1 day')::date as day),
       w as (select id from weddings where groom <> '__selftest__')
  select coalesce(json_agg(json_build_object('day', d.day,
    'weddings', (select count(*) from weddings x join w on w.id = x.id where (x.created_at at time zone 'Asia/Jerusalem')::date = d.day),
    'members', (select count(*) from members x join w on w.id = x.wedding_id where (x.created_at at time zone 'Asia/Jerusalem')::date = d.day),
    'photos', (select count(*) from photos x join w on w.id = x.wedding_id where (x.created_at at time zone 'Asia/Jerusalem')::date = d.day),
    'purchases', (select count(*) from purchases x join w on w.id = x.wedding_id where (x.created_at at time zone 'Asia/Jerusalem')::date = d.day)) order by d.day), '[]'::json)
  from d
$$;

do $$ declare f text; begin
  foreach f in array array['admin_plan_set(uuid, jsonb)', 'admin_notify(uuid, text, text)', 'admin_trends()'] loop
    execute format('revoke execute on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end $$;
