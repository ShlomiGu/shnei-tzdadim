# קוד השרת (Supabase)

הקוד שרץ בפרויקט `yexzrxygjzzgsweiaqcm`, כפי שהוא פרוס בפועל.

- `migrations/` – כל השינויים במסד הנתונים לפי הסדר (טבלאות, פונקציות RPC, הרשאות, תזמונים).
- `functions/` – ה-Edge Functions. `ai-plan` (עריכת לו״ז ומשימות במילים), `push-send` (התראות), `invite` (קישורי הזמנה), `purge` (ניקוי יומי), ו-`selftest*` (בדיקות מקצה לקצה).
- `config.toml` – לכל פונקציה, אם היא דורשת JWT.

## AI
`ai-plan` משתמשת ב-Claude Haiku 5.5 כברירת מחדל (זול ומהיר). אפשר להחליף מודל בלי שינוי קוד עם הסוד `AI_MODEL`.
צריך שיהיה מוגדר הסוד `ANTHROPIC_API_KEY` (או `OPENAI_API_KEY`), אחרת האפליקציה מציגה "ה-AI עוד לא מחובר לשרת".
כל קריאה כותבת ללוג של הפונקציה שורה `{"ai":"usage",...}` עם המודל ומספר הטוקנים.

## פריסה
```
supabase functions deploy ai-plan --project-ref yexzrxygjzzgsweiaqcm
```
שינויים במסד נתונים: קובץ חדש ב-`migrations/` ואז `supabase db push`.
אחרי כל שינוי שנעשה ישירות בלוח הבקרה, כדאי לעדכן גם כאן כדי שהמאגר יישאר זהה למה שרץ.

## ניטור (רק לבעלים)
- עמוד: https://shlomigu.github.io/shnei-tzdadim/monitor.html (נפתח רק עם המפתח `monitor_key` מטבלת `app_secrets`).
- הפונקציה `monitor` מחזירה תמונת מצב (`monitor_stats`), מריצה בדיקות (`check`, ועם `deep` גם את כל ה-selftest ובקשת AI אמיתית) ושומרת אותן ב-`health_runs`.
- `pg_cron` מריץ בדיקה מהירה כל שעה (בדקה 41) ובדיקה מלאה כל לילה ב-04:41.
- שגיאות מהאפליקציה נשמרות ב-`app_events` דרך `log_client_error` (עד 300 בשעה).
- התראות במייל: `.github/workflows/monitor.yml` בודק כל שעה ונכשל כשיש בעיה. צריך להוסיף ב-GitHub סוד בשם `MONITOR_KEY`.

## אחסון ארכיון (Backblaze B2)
90 יום אחרי החתונה, הקבצים המקוריים של אלבום שנשמר לתמיד עוברים מ-Supabase ל-B2, שזול בערך פי 3. התמונות המוקטנות נשארות ב-Supabase.
- המעבר נעשה בפונקציה `purge`, שרצה כל יום. היא מעתיקה, בודקת שהגודל זהה, משנה את הנתיב ל-`c/…`, ורק אז מוחקת מ-Supabase. עד 400MB בכל ריצה.
- הפונקציה `cold` מגישה קובץ מהארכיון. היא מפנה לקישור חתום ל-B2 שתקף לשעה, והדלי נשאר פרטי.
- מחיקת חשבון מוחקת גם את הקבצים שב-B2.

הגדרה, פעם אחת:
1. נכנסים ל-backblaze.com, פותחים חשבון B2 ובוחרים אזור **EU Central**.
2. **Buckets ← Create a Bucket:** דלי פרטי (Private) עם **Default Encryption: Enable**, למשל בשם `shnei-tzdadim-cold`.
3. בהגדרות הדלי, **CORS Rules:** מסמנים "Share everything in this bucket with all HTTPS origins" (נדרש להורדת ZIP מהאתר).
4. **Application Keys ← Add a New Application Key:** גישה רק לדלי הזה, Read and Write.
5. ב-Supabase ← Edge Functions ← Secrets מוסיפים:
   - `B2_KEY_ID`: ה-keyID של המפתח
   - `B2_APP_KEY`: ה-applicationKey
   - `B2_BUCKET`: שם הדלי
   - `B2_ENDPOINT`: הכתובת שמופיעה בדף הדלי תחת Endpoint, עם `https://` בהתחלה

## ניהול (רק לבעלים)
- עמוד: https://shlomigu.github.io/shnei-tzdadim/admin.html, עם אותו מפתח של הניטור (`monitor_key`). אין אליו קישור מהאפליקציה, והוא לא נארז לאפליקציות.
- כל הפעולות עוברות דרך הפונקציה `monitor` (`weddings`, `wedding`, `coupons`, `coupon_save`, `coupon_set`, `grant`, `log`) ונרשמות ב-`admin_log`.
- אחרי 8 מפתחות שגויים מאותה כתובת ב-15 דקות, הכניסה נחסמת לכתובת הזאת.
- קופון (`coupons`) ומתנה ישירה לחתונה נרשמים ב-`grants`, לא ב-`purchases`, כדי שנתוני ההכנסות יישארו נקיים.
- קופונים מממשים רק באתר (`redeem_coupon`), לא באפליקציות: החנויות אוסרות קודים שפותחים תוכן בתשלום.
