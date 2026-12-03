-- Weddings created before the shot limit and the 7-day free album now follow the same rules as new ones.
-- Left alone: protected weddings (Roy and Adi), and any wedding that paid or received a gift or coupon.
update public.weddings w
   set units_quota = case when w.units_quota is null then 60 else w.units_quota end,
       keep_days = case when w.keep_days = 60 then 7 else w.keep_days end,
       version = version + 1
 where not w.protected
   and (w.units_quota is null or w.keep_days = 60)
   and not exists (select 1 from public.purchases p where p.wedding_id = w.id)
   and not exists (select 1 from public.grants g where g.wedding_id = w.id);
insert into public.admin_log (action, detail) values ('rules_for_existing', jsonb_build_object('note', 'existing weddings now have 60 shots and a 7-day free album; protected, paid and gifted weddings unchanged'));
