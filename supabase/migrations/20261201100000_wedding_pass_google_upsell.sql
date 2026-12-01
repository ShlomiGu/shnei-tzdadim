-- Business model v2 (see docs/business-plan.md):
--   pass     - "the full wedding package": kept forever + 10 GB more, one payment for the whole wedding
--   keep     - kept forever
--   storage5 - 5 GB more
-- Payments come from Apple (pay-apple) or Google Play (pay-google).
-- Nudges at the moments people buy: 80% of the space used (on the day), the morning after the wedding, and the archive countdown.
alter table public.purchases drop constraint if exists purchases_provider_check;
alter table public.purchases add constraint purchases_provider_check check (provider in ('apple', 'google', 'web', 'gift'));
alter table public.purchases drop constraint if exists purchases_product_check;
alter table public.purchases add constraint purchases_product_check check (product in ('pass', 'keep', 'storage5'));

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
      update weddings set keep_forever = true, extra_bytes = extra_bytes + 10737418240, version = version + 1 where id = m.wedding_id;
    elsif p_product = 'keep' then
      update weddings set keep_forever = true, version = version + 1 where id = m.wedding_id;
    else
      update weddings set extra_bytes = extra_bytes + 5368709120, version = version + 1 where id = m.wedding_id;
    end if;
    who := m.name;
    t := case p_product when 'pass' then 'החבילה המלאה נפתחה 💛' when 'keep' then 'התמונות נשמרות לתמיד 💛' else 'נוסף מקום לתמונות' end;
    b := case p_product when 'pass' then who || ' פתח/ה את החבילה המלאה: עוד 10GB והאלבום נשמר לתמיד'
                        when 'keep' then who || ' דאג/ה שהאלבום של החתונה יישאר לתמיד'
                        else who || ' הוסיף/ה 5GB לאלבום של החתונה' end;
    perform _notify(_recips(m.wedding_id, '{groom,bride,guest}', '{couple,escort,guest}', null, m.id), t, b, '#plan', 'plan');
  end if;
  select * into w from weddings where id = m.wedding_id;
  return _plan(w);
end $$;
revoke execute on function public.apply_purchase(uuid, text, text, text, jsonb) from public, anon, authenticated;
grant execute on function public.apply_purchase(uuid, text, text, text, jsonb) to service_role;

-- 80% of the space used: tell the couple and the escorts once, while there is still room (usually on the wedding day)
create or replace function public._quota_nudge() returns trigger
language plpgsql security definer set search_path = public as $$
declare w weddings; used bigint;
begin
  if exists (select 1 from notified n where n.kind = 'quota80' and n.ref = new.wedding_id) then return null; end if;
  select * into w from weddings where id = new.wedding_id;
  if w.protected then return null; end if;
  used := _wedding_bytes(w.id);
  if used >= 0.8 * (1073741824 + w.extra_bytes) then
    insert into notified (kind, ref, val) values ('quota80', w.id, used::text) on conflict do nothing;
    perform _notify(_recips(w.id, '{groom,bride}', '{couple,escort}', null, null),
      'המקום לתמונות כמעט נגמר 📸', 'נוצלו ' || round(100.0 * used / (1073741824 + w.extra_bytes)) || '% מהמקום. כדי שאף תמונה לא תיפול, אפשר להוסיף מקום עכשיו', '#plan', 'plan');
  end if;
  return null;
end $$;
revoke execute on function public._quota_nudge() from public, anon, authenticated;
drop trigger if exists photos_quota_nudge on public.photos;
create trigger photos_quota_nudge after insert on public.photos for each row execute function public._quota_nudge();

-- daily, from the purge function: the morning after the wedding, then 30, 7 and 1 days before the archive
create or replace function public.archive_tick(p_limit int default 300) returns json
language plpgsql security definer set search_path = public as $$
declare wr record; d int; k text;
begin
  for wr in select * from weddings x where not x.keep_forever and not x.protected and x.archived_at is null loop
    d := (wr.wdate + 60) - (now() at time zone 'Asia/Jerusalem')::date;
    if d = 59 and not exists (select 1 from notified n where n.kind = 'album_ready' and n.ref = wr.id) then
      insert into notified (kind, ref, val) values ('album_ready', wr.id, '') on conflict do nothing;
      perform _notify(_recips(wr.id, '{groom,bride,guest}', '{couple,escort,guest}', null, null),
        'האלבום של החתונה מוכן 💛', 'כל התמונות משני הצדדים במקום אחד. שמרו אותו לתמיד לפני שהמקורות עוברים לארכיון', '#plan', 'plan');
    end if;
    k := case when d = 30 then 'archive30' when d = 7 then 'archive7' when d = 1 then 'archive1' end;
    if k is not null and not exists (select 1 from notified n where n.kind = k and n.ref = wr.id) then
      insert into notified (kind, ref, val) values (k, wr.id, d::text) on conflict do nothing;
      perform _notify(_recips(wr.id, '{groom,bride,guest}', '{couple,escort,guest}', null, null),
        case when d = 1 then 'מחר האלבום עובר לארכיון' else 'בעוד ' || d || ' ימים האלבום עובר לארכיון' end,
        'אחרי זה יישארו רק תמונות מוקטנות. אפשר להוריד הכל עכשיו או לשמור את האלבום לתמיד', '#plan', 'archive');
    end if;
  end loop;
  return (
    with due as (
      select p.id, p.path from photos p join weddings w on w.id = p.wedding_id
       where not w.keep_forever and not w.protected and w.archived_at is null
         and (w.wdate + 60) <= (now() at time zone 'Asia/Jerusalem')::date
         and p.archived_at is null and p.path <> p.thumb_path
       limit p_limit)
    select json_build_object(
      'ids', coalesce((select json_agg(id) from due), '[]'::json),
      'paths', coalesce((select json_agg(due.path) from due
                          where not exists (select 1 from photos q where q.thumb_path = due.path)
                            and not exists (select 1 from weddings w where due.path in (w.cover_path, w.cover_thumb, w.share_path))), '[]'::json)));
end $$;
revoke execute on function public.archive_tick(int) from public, anon, authenticated;
grant execute on function public.archive_tick(int) to service_role;

-- pay-google checks that a Play purchase was made by the member who delivers it
create or replace function public.member_id_for_token(p_token uuid) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare m members;
begin
  m := _member(p_token);
  return m.id;
end $$;
revoke execute on function public.member_id_for_token(uuid) from public, anon, authenticated;
grant execute on function public.member_id_for_token(uuid) to service_role;
