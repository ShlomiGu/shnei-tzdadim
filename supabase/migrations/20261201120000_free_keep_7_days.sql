-- Free plan: the full album is kept 7 days after the wedding (was 60), then archived (small copies stay).
-- Weddings that already exist keep the 60 days they were promised.
-- Reminders: the morning after the wedding, then 3 days and 1 day before the archive (30/7 too for 60-day weddings).
-- Also: the storage upload guard follows the wedding's quota (it was a flat 4 GB, below what the full package gives).
alter table public.weddings add column if not exists keep_days int not null default 7;
update public.weddings set keep_days = 60 where created_at < now();

create or replace function public._plan(w weddings) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'bytes', _wedding_bytes(w.id),
    'quota_bytes', 1073741824 + w.extra_bytes,
    'keep_days', w.keep_days,
    'keep_forever', w.keep_forever or w.protected,
    'archive_on', case when w.keep_forever or w.protected then null else w.wdate + w.keep_days end,
    'days_left', case when w.keep_forever or w.protected then null else (w.wdate + w.keep_days) - (now() at time zone 'Asia/Jerusalem')::date end,
    'archived', w.archived_at is not null,
    'purchases', coalesce((select json_agg(json_build_object('product', p.product, 'at', p.created_at, 'by', coalesce(mm.name, '')) order by p.created_at)
                            from purchases p left join members mm on mm.id = p.member_id where p.wedding_id = w.id), '[]'::json))
$$;
revoke execute on function public._plan(weddings) from public, anon, authenticated;

create or replace function public.wedding_upload_ok(p_id text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from weddings w where w.id::text = p_id and w.archived_at is null
                   and (w.keep_forever or w.protected or now() < (w.wdate + w.keep_days + 1)::timestamptz)
                   and (select coalesce(sum((o.metadata->>'size')::bigint), 0) from storage.objects o
                         where o.bucket_id = 'photos' and o.name like p_id || '/%') < greatest(4294967296, 2147483648 + w.extra_bytes))
$$;
grant execute on function public.wedding_upload_ok(text) to anon, authenticated;

create or replace function public.archive_tick(p_limit int default 300) returns json
language plpgsql security definer set search_path = public as $$
declare wr record; d int; k text;
begin
  for wr in select * from weddings x where not x.keep_forever and not x.protected and x.archived_at is null loop
    d := (wr.wdate + wr.keep_days) - (now() at time zone 'Asia/Jerusalem')::date;
    if d = wr.keep_days - 1 and not exists (select 1 from notified n where n.kind = 'album_ready' and n.ref = wr.id) then
      insert into notified (kind, ref, val) values ('album_ready', wr.id, '') on conflict do nothing;
      perform _notify(_recips(wr.id, '{groom,bride,guest}', '{couple,escort,guest}', null, null),
        'האלבום של החתונה מוכן 💛',
        'כל התמונות משני הצדדים במקום אחד. ' || case when wr.keep_days <= 7 then 'בחינם הוא נשמר רק שבוע' else 'שמרו אותו לתמיד לפני שהמקורות עוברים לארכיון' end,
        '#plan', 'plan');
    end if;
    k := case when d < wr.keep_days - 1 then case d when 30 then 'archive30' when 7 then 'archive7' when 3 then 'archive3' when 1 then 'archive1' end end;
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
         and (w.wdate + w.keep_days) <= (now() at time zone 'Asia/Jerusalem')::date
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

create or replace function public.archive_done(p_ids uuid[]) returns json
language plpgsql security definer set search_path = public as $$
declare n int; wr record;
begin
  update photos set path = thumb_path, kind = 'image', duration = null, archived_at = now()
   where id = any (coalesce(p_ids, '{}')) and archived_at is null;
  get diagnostics n = row_count;
  for wr in select w.* from weddings w
             where not w.keep_forever and not w.protected and w.archived_at is null
               and (w.wdate + w.keep_days) <= (now() at time zone 'Asia/Jerusalem')::date
               and not exists (select 1 from photos p where p.wedding_id = w.id and p.archived_at is null and p.path <> p.thumb_path) loop
    update weddings set archived_at = now(), version = version + 1 where id = wr.id;
    perform _notify(_recips(wr.id, '{groom,bride,guest}', '{couple,escort,guest}', null, null),
      'האלבום עבר לארכיון', 'התמונות המוקטנות נשארות באפליקציה. תודה שחגגתם איתנו 💛', '#album', 'archive');
  end loop;
  return json_build_object('archived_photos', n);
end $$;
revoke execute on function public.archive_done(uuid[]) from public, anon, authenticated;
grant execute on function public.archive_done(uuid[]) to service_role;
