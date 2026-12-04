-- A wedding whose free album is over but has no originals left to remove (no photos, or only thumbnails)
-- was marked archived only on a night when some other wedding had photos to archive. Close those every night too.
select cron.schedule('shnei-tzdadim-archive-close', '47 3 * * *', $job$select public.archive_done('{}'::uuid[])$job$);
