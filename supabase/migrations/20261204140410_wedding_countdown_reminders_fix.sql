-- Reminders before the wedding: a week before, the evening before, and on the morning itself (Israel time).
-- Each one is sent once per wedding date to the couple and the escorts of both sides. The time is a parameter so it can be tested.
drop function if exists public._notify_remind();
create or replace function public._notify_remind(p_now timestamptz default now()) returns void language plpgsql security definer set search_path to 'public' as $$
declare r record; il timestamp := p_now at time zone 'Asia/Jerusalem'; today date := (p_now at time zone 'Asia/Jerusalem')::date;
        v_kind text; ttl text; body text;
begin
  for r in select w.*, (w.wdate - today) d from weddings w
            where w.archived_at is null and w.revealed_at is null and w.wdate between today and today + 7
  loop
    v_kind := case when r.d = 7 and il::time between time '18:00' and time '21:00' then 'rem7'
                   when r.d = 1 and il::time between time '18:00' and time '21:00' then 'rem1'
                   when r.d = 0 and il::time between time '07:30' and time '11:00' and p_now < r.reveal_at - interval '1 hour' then 'rem0' end;
    continue when v_kind is null;
    continue when exists (select 1 from notified x where x.kind = v_kind and x.ref = r.id and x.val = r.wdate::text);
    insert into notified (kind, ref, val) values (v_kind, r.id, r.wdate::text) on conflict (kind, ref) do update set val = excluded.val, at = now();
    if v_kind = 'rem7' then
      ttl := 'עוד שבוע החתונה 💍';
      body := 'זה הזמן לצרף את המלווים של שני הצדדים ולסגור את הלו״ז של היום, כדי שביום עצמו רק תצלמו';
    elsif v_kind = 'rem1' then
      ttl := 'מחר החתונה של ' || r.groom || ' ו' || r.bride || ' ✨';
      body := 'מחר כל צד מצלם את הבוקר שלו, והכל נשאר נעול עד החופה. פתחו עכשיו ובדקו שכולם בפנים';
    else
      ttl := 'מזל טוב, היום זה קורה 🤍';
      body := 'מתחילים לצלם את ההכנות. כל מה שתעלו נשאר נעול עד החשיפה ב-' || to_char(r.reveal_at at time zone 'Asia/Jerusalem', 'HH24:MI');
    end if;
    perform _notify(_recips(r.id, '{groom,bride}', '{couple,escort}', null), ttl, body, case when v_kind = 'rem0' then '#album' else '#home' end, v_kind);
  end loop;
end $$;
revoke all on function public._notify_remind(timestamptz) from public, anon, authenticated;
