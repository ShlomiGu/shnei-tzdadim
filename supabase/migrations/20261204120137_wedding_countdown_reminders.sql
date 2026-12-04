-- Reminders before the wedding: a week before, the evening before, and on the morning itself.
-- (first version; replaced by the follow-up migration that takes the time as a parameter)
select cron.schedule('shnei-tzdadim-remind', '*/15 * * * *', $job$select public._notify_remind()$job$);
