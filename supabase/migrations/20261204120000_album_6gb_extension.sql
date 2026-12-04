-- "Keeping forever" must stay profitable for every wedding, also the heaviest one, for decades.
--   - The package ("צלמו חופשי") now gives a 6 GB album (was 11): about 9,000 photos, or close to 3 hours of video.
--     It is sold as shooting freely, without a promise of "unlimited"; when the album fills up, people are told
--     and can extend it.
--   - New product 'extra2': 2 GB more for ₪29.90 (profitable for 30 years at today's storage prices).
--     'storage5' (5 GB for ₪29.90) is no longer offered; a purchase of it is still honoured.
--   - Weddings that already got a package (bought or gifted) keep what they have.
--   - last_seen_at: when someone last opened the wedding, for the terms' rule on albums nobody opens for years.
alter table public.purchases drop constraint if exists purchases_product_check;
alter table public.purchases add constraint purchases_product_check check (product in ('pass', 'keep', 'storage5', 'extra2'));
alter table public.weddings add column if not exists last_seen_at timestamptz;

create or replace function public.apply_purchase(p_token uuid, p_provider text, p_txn text, p_product text, p_raw jsonb)
returns json language plpgsql security definer set search_path = public as $$
declare m members; w weddings; new_id uuid; who text; t text; b text;
begin
  m := _member(p_token);
  if p_product not in ('pass', 'keep', 'storage5', 'extra2') then raise exception 'bad_product' using errcode = 'P0001'; end if;
  insert into purchases (wedding_id, member_id, provider, txn, product, raw)
  values (m.wedding_id, m.id, p_provider, left(p_txn, 200), p_product, p_raw)
  on conflict (provider, txn) do nothing
  returning id into new_id;
  if new_id is not null then
    if p_product = 'pass' then
      -- 1 GB base + 5 GB = a 6 GB album
      update weddings set keep_forever = true, units_quota = null, extra_bytes = extra_bytes + 5368709120, version = version + 1 where id = m.wedding_id;
    elsif p_product = 'keep' then
      update weddings set keep_forever = true, version = version + 1 where id = m.wedding_id;
    elsif p_product = 'extra2' then
      update weddings set extra_bytes = extra_bytes + 2147483648, version = version + 1 where id = m.wedding_id;
    else
      update weddings set extra_bytes = extra_bytes + 5368709120, version = version + 1 where id = m.wedding_id;
    end if;
    who := m.name;
    t := case p_product when 'pass' then 'חבילת צלמו חופשי נפתחה 💛' when 'keep' then 'התמונות נשמרות לתמיד 💛' else 'האלבום הורחב' end;
    b := case p_product when 'pass' then who || ' פתח/ה את החבילה: מצלמים חופשי, והאלבום נשמר לתמיד'
                        when 'keep' then who || ' דאג/ה שהאלבום של החתונה יישאר לתמיד'
                        else who || ' הוסיף/ה מקום לאלבום של החתונה' end;
    perform _notify(_recips(m.wedding_id, '{groom,bride,guest}', '{couple,escort,guest}', null, m.id), t, b, '#plan', 'plan');
    delete from notified where kind = 'album80' and ref = m.wedding_id;   -- the next time it fills up, tell them again
  end if;
  select * into w from weddings where id = m.wedding_id;
  return _plan(w);
end $$;
revoke execute on function public.apply_purchase(uuid, text, text, text, jsonb) from public, anon, authenticated;
grant execute on function public.apply_purchase(uuid, text, text, text, jsonb) to service_role;

-- a gifted package (coupon or owner grant) is the same 6 GB album
create or replace function public._grant_apply(p_wid uuid, g jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare pass boolean := coalesce((g->>'pass')::boolean, false);
begin
  update weddings set
    keep_forever = keep_forever or pass or coalesce((g->>'keep')::boolean, false),
    units_quota = case when pass or coalesce((g->>'unlimited')::boolean, false) or units_quota is null then null
                       else units_quota + coalesce((g->>'units')::int, 0) end,
    extra_bytes = extra_bytes + (case when pass then 5368709120 else 0 end) + coalesce((g->>'gb')::bigint, 0) * 1073741824,
    keep_days = keep_days + coalesce((g->>'days')::int, 0),
    version = version + 1
  where id = p_wid;
end $$;
revoke execute on function public._grant_apply(uuid, jsonb) from public, anon, authenticated;

create or replace function public._grant_text(g jsonb) returns text
language sql immutable as $$
  select case when (g->>'pass')::boolean then 'חבילת צלמו חופשי: מצלמים חופשי, והאלבום נשמר לתמיד'
    else coalesce(nullif(concat_ws(', ',
      case when (g->>'keep')::boolean then 'האלבום נשמר לתמיד' end,
      case when (g->>'unlimited')::boolean then 'מצלמים חופשי' end,
      case when g ? 'units' then 'עוד ' || (g->>'units') || ' צילומים' end,
      case when g ? 'gb' then 'עוד מקום לאלבום' end,
      case when g ? 'days' then 'האלבום נשמר עוד ' || (g->>'days') || ' ימים' end), ''), 'מתנה') end
$$;

-- free weddings: 80% of the free shots. Weddings with a package: 80% of the album.
create or replace function public._quota_nudge() returns trigger
language plpgsql security definer set search_path = public as $$
declare w weddings; pct int; k text;
begin
  select * into w from weddings where id = new.wedding_id;
  if w.protected then return null; end if;
  k := case when w.units_quota is not null then 'quota80' else 'album80' end;
  if exists (select 1 from notified n where n.kind = k and n.ref = w.id) then return null; end if;
  if w.units_quota is not null then
    pct := round(100.0 * _wedding_units(w.id) / w.units_quota);
  else
    pct := round(100.0 * _wedding_bytes(w.id) / (1073741824 + w.extra_bytes));
  end if;
  if pct >= 80 then
    insert into notified (kind, ref, val) values (k, w.id, pct::text) on conflict do nothing;
    if k = 'quota80' then
      perform _notify(_recips(w.id, '{groom,bride}', '{couple,escort}', null, null),
        'הצילומים החינמיים כמעט נגמרו 📸', 'כדי שאף רגע לא יפוספס, אפשר לפתוח את חבילת צלמו חופשי עכשיו', '#plan', 'plan');
    else
      perform _notify(_recips(w.id, '{groom,bride}', '{couple,escort}', null, null),
        'האלבום כמעט מלא 📸', 'צילמתם המון! כדי להמשיך להעלות, אפשר להרחיב את האלבום', '#plan', 'plan');
    end if;
  end if;
  return null;
end $$;
revoke execute on function public._quota_nudge() from public, anon, authenticated;

-- the plan, plus what this member used; also notes (once a day) that the wedding was opened
create or replace function public.wedding_plan(p_token uuid) returns json
language plpgsql volatile security definer set search_path = public as $$
declare m members; w weddings;
begin
  m := _member(p_token);
  select * into w from weddings where id = m.wedding_id;
  if w.last_seen_at is null or w.last_seen_at < now() - interval '1 day' then
    update weddings set last_seen_at = now() where id = w.id;
  end if;
  return (_plan(w)::jsonb || jsonb_build_object(
    'my_units', (select coalesce(sum(units), 0) from photos where member_id = m.id and deleted_at is null and purged_at is null),
    'role', m.role))::json;
end $$;
revoke execute on function public.wedding_plan(uuid) from public;
grant execute on function public.wedding_plan(uuid) to anon, authenticated;
