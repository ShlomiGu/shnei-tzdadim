-- Free plan counted in shots, not gigabytes (docs: reports/מחקר עסקי שני צדדים.md, real data from the first wedding: 143 shots):
--   every new wedding gets 60 free shots; a photo is 1, a video 3 / 5 / 8 (up to 15s / 30s / longer).
--   People only see a progress bar, never the arithmetic.
--   Each guest (QR) has a personal "film" of 15 shots, also after the wedding paid (it is about quality, not money).
--   The full package removes the shot limit (the byte quota stays as the safety cap).
-- Weddings created before this change keep the old rules (no shot limit).
-- Also: a second package product for the price test (₪129.90), and cold storage after 90 days instead of a year.
alter table public.weddings add column if not exists units_quota int default 60;   -- null = no shot limit
update public.weddings set units_quota = null where created_at < now();
alter table public.weddings add column if not exists guest_units int not null default 15;
alter table public.photos add column if not exists units smallint not null default 1;

create or replace function public._units(p_kind text, p_duration real) returns int
language sql immutable as $$
  select case when p_kind <> 'video' then 1 when coalesce(p_duration, 0) <= 15 then 3 when p_duration <= 30 then 5 else 8 end
$$;
update public.photos set units = _units(kind, duration) where units <> _units(kind, duration);

create or replace function public._wedding_units(p_wid uuid) returns int
language sql stable security definer set search_path = public as $$
  select coalesce(sum(units), 0)::int from photos where wedding_id = p_wid and deleted_at is null and purged_at is null
$$;
revoke execute on function public._wedding_units(uuid) from public, anon, authenticated;

create or replace function public._plan(w weddings) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'bytes', _wedding_bytes(w.id),
    'quota_bytes', 1073741824 + w.extra_bytes,
    'units', _wedding_units(w.id),
    'units_quota', case when w.protected then null else w.units_quota end,
    'guest_units', w.guest_units,
    'keep_days', w.keep_days,
    'keep_forever', w.keep_forever or w.protected,
    'archive_on', case when w.keep_forever or w.protected then null else w.wdate + w.keep_days end,
    'days_left', case when w.keep_forever or w.protected then null else (w.wdate + w.keep_days) - (now() at time zone 'Asia/Jerusalem')::date end,
    'archived', w.archived_at is not null,
    'purchases', coalesce((select json_agg(json_build_object('product', p.product, 'at', p.created_at, 'by', coalesce(mm.name, '')) order by p.created_at)
                            from purchases p left join members mm on mm.id = p.member_id where p.wedding_id = w.id), '[]'::json))
$$;
revoke execute on function public._plan(weddings) from public, anon, authenticated;

-- the plan, plus what this member used (a guest's own film)
create or replace function public.wedding_plan(p_token uuid) returns json
language plpgsql stable security definer set search_path = public as $$
declare m members; w weddings;
begin
  m := _member(p_token);
  select * into w from weddings where id = m.wedding_id;
  return (_plan(w)::jsonb || jsonb_build_object(
    'my_units', (select coalesce(sum(units), 0) from photos where member_id = m.id and deleted_at is null and purged_at is null),
    'role', m.role))::json;
end $$;
revoke execute on function public.wedding_plan(uuid) from public;
grant execute on function public.wedding_plan(uuid) to anon, authenticated;

create or replace function public.add_media(p_token uuid, p_kind text, p_path text, p_thumb text, p_blur text, p_w integer, p_h integer, p_duration real, p_caption text, p_vis text, p_task uuid)
 returns uuid language plpgsql security definer set search_path = public as $function$
declare m members; w weddings; pid uuid; v text := p_vis; esc boolean := false; k text := case when p_kind = 'video' then 'video' else 'image' end; re text; u int;
begin
  m := _member(p_token);
  select * into w from weddings where id = m.wedding_id;
  re := '^' || w.id::text || '/[A-Za-z0-9_-]{8,80}\.(jpg|webp|mp4|mov|webm)$';
  if coalesce(p_path, '') !~ re or coalesce(p_thumb, '') !~ re or p_path like '%/cover-%' or p_thumb like '%/cover-%' then raise exception 'bad_path'; end if;
  select id into pid from photos where path = p_path and member_id = m.id;
  if pid is not null then return pid; end if;
  if w.archived_at is not null then raise exception 'archived' using errcode = 'P0001'; end if;
  u := _units(k, p_duration);
  if m.role = 'guest' and (select coalesce(sum(units), 0) from photos where member_id = m.id and deleted_at is null and purged_at is null) + u > w.guest_units then
    raise exception 'guest_full' using errcode = 'P0001';
  end if;
  if w.units_quota is not null and not w.protected and _wedding_units(w.id) + u > w.units_quota then raise exception 'quota_full' using errcode = 'P0001'; end if;
  if _wedding_bytes(w.id) > 1073741824 + w.extra_bytes then raise exception 'quota_full' using errcode = 'P0001'; end if;
  if exists (select 1 from photos where path in (p_path, p_thumb) or thumb_path in (p_path, p_thumb))
     or w.cover_path in (p_path, p_thumb) or w.cover_thumb in (p_path, p_thumb) or w.share_path in (p_path, p_thumb) then
    raise exception 'bad_path';
  end if;
  if p_blur is not null and (length(p_blur) > 6000 or p_blur !~ '^data:image/(jpeg|webp);base64,') then p_blur := null; end if;
  if m.role = 'guest' then v := 'team'; p_task := null;
  else
    if v = 'escorts' then v := 'team'; esc := true; end if;
    if v not in ('team','teaser','secret') then v := 'team'; end if;
    if v = 'teaser' and _revealed(w) then v := 'team'; end if;
  end if;
  insert into photos (wedding_id, team, member_id, kind, path, thumb_path, blur, w, h, duration, caption, vis, share_escorts, task_id, units)
  values (w.id, m.team, m.id, k, p_path, p_thumb, p_blur, p_w, p_h, p_duration, left(coalesce(p_caption, ''), 200), v, esc, p_task, u)
  returning id into pid;
  if p_task is not null then
    update tasks set done = true, done_by = m.id, done_side = m.team, done_at = now(), photo_id = pid
     where id = p_task and wedding_id = w.id and side in (m.team, 'all') and not done and not deleted;
  end if;
  return pid;
end $function$;

-- the full package also removes the shot limit
create or replace function public.apply_purchase(p_token uuid, p_provider text, p_txn text, p_product text, p_raw jsonb)
returns json language plpgsql security definer set search_path = public as $$
declare m members; w weddings; new_id uuid; who text; t text; b text;
begin
  m := _member(p_token);
  if p_product not in ('pass', 'keep', 'storage5') then raise exception 'bad_product' using errcode = 'P0001'; end if;
  insert into purchases (wedding_id, member_id, provider, txn, product, raw)
  values (m.wedding_id, m.id, p_provider, left(p_txn, 200), p_product, p_raw)
  on conflict (provider, txn) do nothing
  returning id into new_id;
  if new_id is not null then
    if p_product = 'pass' then
      update weddings set keep_forever = true, units_quota = null, extra_bytes = extra_bytes + 10737418240, version = version + 1 where id = m.wedding_id;
    elsif p_product = 'keep' then
      update weddings set keep_forever = true, version = version + 1 where id = m.wedding_id;
    else
      update weddings set extra_bytes = extra_bytes + 5368709120, version = version + 1 where id = m.wedding_id;
    end if;
    who := m.name;
    t := case p_product when 'pass' then 'החבילה המלאה נפתחה 💛' when 'keep' then 'התמונות נשמרות לתמיד 💛' else 'נוסף מקום לתמונות' end;
    b := case p_product when 'pass' then who || ' פתח/ה את החבילה המלאה: צילומים בלי הגבלה, והאלבום נשמר לתמיד'
                        when 'keep' then who || ' דאג/ה שהאלבום של החתונה יישאר לתמיד'
                        else who || ' הוסיף/ה מקום לאלבום של החתונה' end;
    perform _notify(_recips(m.wedding_id, '{groom,bride,guest}', '{couple,escort,guest}', null, m.id), t, b, '#plan', 'plan');
  end if;
  select * into w from weddings where id = m.wedding_id;
  return _plan(w);
end $$;
revoke execute on function public.apply_purchase(uuid, text, text, text, jsonb) from public, anon, authenticated;
grant execute on function public.apply_purchase(uuid, text, text, text, jsonb) to service_role;

-- 80% of the free shots (or of the space): tell the couple and the escorts once
create or replace function public._quota_nudge() returns trigger
language plpgsql security definer set search_path = public as $$
declare w weddings; used bigint; pct int;
begin
  if exists (select 1 from notified n where n.kind = 'quota80' and n.ref = new.wedding_id) then return null; end if;
  select * into w from weddings where id = new.wedding_id;
  if w.protected then return null; end if;
  if w.units_quota is not null then
    pct := round(100.0 * _wedding_units(w.id) / w.units_quota);
  else
    used := _wedding_bytes(w.id);
    pct := round(100.0 * used / (1073741824 + w.extra_bytes));
  end if;
  if pct >= 80 then
    insert into notified (kind, ref, val) values ('quota80', w.id, pct::text) on conflict do nothing;
    perform _notify(_recips(w.id, '{groom,bride}', '{couple,escort}', null, null),
      'המקום לצילומים כמעט נגמר 📸', 'כדי שאף רגע לא יפוספס, אפשר לפתוח את החבילה המלאה עכשיו', '#plan', 'plan');
  end if;
  return null;
end $$;
revoke execute on function public._quota_nudge() from public, anon, authenticated;

-- cold storage 90 days after the wedding (was a year): the originals are rarely opened after the first weeks
create or replace function public.cold_tick(p_limit int default 40) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', x.id, 'path', x.path)), '[]'::json) from (
    select p.id, p.path from photos p join weddings w on w.id = p.wedding_id
     where (w.keep_forever or w.protected) and w.archived_at is null
       and w.wdate + 90 <= (now() at time zone 'Asia/Jerusalem')::date
       and p.cold_at is null and p.archived_at is null and p.purged_at is null and p.deleted_at is null
       and p.path <> p.thumb_path and p.path not like 'c/%'
       and not exists (select 1 from photos q where q.thumb_path = p.path)
       and p.path not in (coalesce(w.cover_path, ''), coalesce(w.cover_thumb, ''), coalesce(w.share_path, ''))
     order by p.created_at
     limit p_limit) x
$$;
revoke execute on function public.cold_tick(int) from public, anon, authenticated;
grant execute on function public.cold_tick(int) to service_role;
