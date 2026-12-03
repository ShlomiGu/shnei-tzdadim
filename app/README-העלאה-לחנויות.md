# שני צדדים · העלאה ל-App Store ול-Google Play

בתיקייה הזו יש כל מה שצריך: פרויקט אפליקציה מוכן לאייפון ולאנדרואיד, אייקונים ומסכי פתיחה בכל הגדלים, צילומי מסך לחנויות, טקסטים לדף האפליקציה, הערות לבודקים של אפל ותשובות לשאלוני הפרטיות.

## מה צריך מראש

| | אייפון (App Store) | אנדרואיד (Google Play) |
|---|---|---|
| חשבון מפתח | Apple Developer Program, 99$ לשנה. אישור לוקח 1–2 ימים | Google Play Console, 25$ חד-פעמי. אימות זהות לוקח כמה ימים |
| מחשב | Mac עם Xcode 16 ומעלה | כל מחשב עם Android Studio |
| בדיקה של החנות | בדרך כלל 1–3 ימים | חשבון אישי חדש: חייבים קודם בדיקה סגורה עם 12 בודקים במשך 14 יום. חשבון ארגוני פטור |
| תוכנות | Node.js 20 ומעלה | Node.js 20 ומעלה |

## שלב 1: הכנה (פעם אחת)

```bash
cd app-build
npm install
npm run sync        # מעתיק את האתר העדכני לאפליקציה ומעדכן את שני הפרויקטים
```

`npm run sync` לוקח את הקבצים מהתיקייה `../shnei-tzdadim/site` (הריפו מ-GitHub). אם הריפו שמור במקום אחר, הריצו `SITE_DIR=/הנתיב/לתיקיית/site npm run sync`. אם אין ריפו בכלל, התיקייה `www` כבר מכילה עותק עדכני והאפליקציה תעבוד איתו.

## שלב 2: אייפון

1. `npm run ios` פותח את הפרויקט ב-Xcode.
2. בחרו את הפרויקט App ← לשונית **Signing & Capabilities** ← **Team**: החשבון שלכם. מזהה האפליקציה הוא `com.shneitzdadim.app`. אם הוא תפוס, שנו אותו גם כאן וגם ב-`capacitor.config.json`.
3. חברו אייפון ולחצו ▶ כדי לנסות. בפעם הראשונה Xcode מוריד את חבילות Capacitor, וזה לוקח דקה.
4. ב-App Store Connect: **My Apps ← + ← New App**, שם "שני צדדים", שפה ראשית עברית, אותו Bundle ID.
5. ב-Xcode: בחרו **Any iOS Device** ← **Product ← Archive** ← **Distribute App ← App Store Connect ← Upload**.
6. ב-App Store Connect מלאו את דף האפליקציה:
   - **טקסטים:** הכל מ-`store/listing-he.txt`.
   - **צילומי מסך:** `store/screenshots/ios/6.9/` (‏1320×2868) ו-`store/screenshots/ios/6.5/` (‏1284×2778), שישה בכל גודל. אפשר להעלות אותם גם אוטומטית, ראו "החלפת התמונות בחנויות" למטה.
   - **פרטיות:** `store/privacy-answers.txt`.
   - **הערות לבודקים:** `store/review-notes.txt`. יש שם קודים של חתונת דמו שכבר הכנתי בשרת.
   - **כתובת מדיניות פרטיות:** https://shlomigu.github.io/shnei-tzdadim/privacy.html
7. בחרו את הגרסה שהעליתם ולחצו **Submit for Review**.

## שלב 3: אנדרואיד

1. `npm run android` פותח את הפרויקט ב-Android Studio. בפעם הראשונה הוא מוריד את Gradle, וזה לוקח כמה דקות.
2. **Build ← Generate Signed App Bundle ← Android App Bundle** ← צרו מפתח חדש (keystore). **שמרו את הקובץ ואת הסיסמה. בלעדיהם אי אפשר לעדכן את האפליקציה אף פעם.**
3. ב-Play Console: **Create app** ← שם "שני צדדים", חינם.
4. מלאו את דף האפליקציה:
   - **טקסטים:** מ-`store/listing-he.txt`.
   - **אייקון:** `store/screenshots/android/icon-512.png`.
   - **תמונה ראשית (Feature graphic):** `store/screenshots/android/feature-graphic.png`.
   - **צילומי מסך:** `store/screenshots/android/phone/` (‏1080×1920), שישה.
5. **Data safety** ו-**Content rating**: התשובות ב-`store/privacy-answers.txt`.
6. העלו את קובץ ה-`.aab` למסלול **Internal testing** כדי לנסות, ואחר כך ל-**Production**.

## שלב 4: עדכונים בעתיד

השינויים באתר מגיעים לאפליקציה רק אחרי `npm run sync` והעלאה של גרסה חדשה. בכל גרסה מעלים את מספר הגרסה:
- **iOS:** ב-Xcode, Version ו-Build.
- **Android:** `versionCode` ו-`versionName` ב-`android/app/build.gradle`.

## מה כבר מוגדר בפרויקט

- **שם ושפה:** "שני צדדים", עברית ומימין לשמאל.
- **iOS:** הודעות הרשאה בעברית למצלמה, מיקרופון וגלריה (בלעדיהן אפל דוחה), אייפון בלבד (כך לא דורשים צילומי מסך לאייפד), אייקון בלי שקיפות.
- **Android:** יעד Android 15 כפי שגוגל דורשת, הרשאות מצלמה, מיקרופון ומדיה.
- **שמירה לגלריה:** כפתור "שמירה" באפליקציה פותח את גיליון השיתוף של המכשיר ("שמור תמונה" / "שמור סרטון").
- **קישורי הזמנה:** מהאפליקציה הם תמיד מובילים לאתר, כך שגם מי שאין לו את האפליקציה יכול להצטרף.
- **אייקונים ומסכי פתיחה:** בכל הגדלים, כולל מצב כהה. המקור ב-`assets/`, ואפשר ליצור מחדש עם `npm run assets`.

## דברים שאפל עלולה להעיר עליהם

- **סעיף 4.2 (אפליקציה שהיא רק אתר):** אפל דוחה לפעמים אפליקציות שעוטפות אתר. לטובתנו עומדים צילום מהמצלמה, שמירה לגלריה, שיתוף מערכת ומסך פתיחה. אם בכל זאת ידחו, אפשר להוסיף התראות push כשמגיע טיזר או ברגע החשיפה, וזה בדרך כלל מספיק.
- **סעיף 1.2 (תוכן שמשתמשים מעלים):** אפל מבקשת דרך לדווח על תוכן פוגעני ולחסום משתמש. החתונה סגורה לבעלי קוד, וזה עוזר, אבל אם יבקשו, אוסיף כפתור "דיווח" בתמונה ואפשרות להסיר משתמש.
- **סעיף 5.1.1 (מחיקת משתמש):** אם יבקשו מחיקת משתמש מתוך האפליקציה, אפשר להוסיף כפתור "מחיקת המשתמש שלי" בהגדרות.

## תשלומים (גרסה 1.1)

המודל המלא ב-`docs/business-plan.md`. שלושה מוצרים חד-פעמיים (Consumable) לכל החתונה:
`com.shneitzdadim.app.pass` ‏(₪99.90), `com.shneitzdadim.app.keep` ‏(₪59.90), `com.shneitzdadim.app.storage5` ‏(₪29.90).

### אייפון
- **Paid Apps Agreement:** ב-App Store Connect ← Business, חתמו על ההסכם ומלאו בנק ומס. בלי זה אי אפשר למכור.
- המוצרים נוצרים לבד בשחרור (`asc.py iaps`) ונשלחים לבדיקה יחד עם הגרסה. צילום המסך לבודקים: `store/iap-review.png`.
- כדאי להירשם ל-**App Store Small Business Program**, שמוריד את העמלה ל-15%.

### אנדרואיד (Google Play)
1. ב-Play Console צרו את האפליקציה `com.shneitzdadim.app` והגדירו **Payments profile**.
2. צרו מפתח העלאה:
   `keytool -genkeypair -v -keystore upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000`
3. ב-GitHub ← Settings ← Secrets הוסיפו: `ANDROID_KEYSTORE_B64` (הפלט של `base64 -w0 upload.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (‏`upload`), ואם הסיסמה של המפתח שונה גם `ANDROID_KEY_PASSWORD`.
4. ב-Google Cloud צרו Service Account עם מפתח JSON, ובחשבון Play Console ← Users and permissions הזמינו את המייל שלו עם ההרשאות: Release apps, Manage store presence, View financial data ו-Manage orders.
   - ב-GitHub: הסוד `PLAY_SERVICE_ACCOUNT_JSON` (כל קובץ ה-JSON).
   - ב-Supabase ← Edge Functions ← Secrets: `GOOGLE_PLAY_SA_JSON` (אותו JSON). איתו `pay-google` מאמתת רכישות.
5. שחרור: דחיפת תג `android-v1.1` (או Actions ← Android · Google Play ← Run). הוא בונה, חותם, מעלה למסלול internal ויוצר את המוצרים.
   ההעלאה הראשונה של אפליקציה חדשה לפעמים חייבת להיעשות ידנית: הורידו את ה-`.aab` מהריצה והעלו אותו ב-Play Console.

## החלפת התמונות בחנויות (בלי גרסה חדשה)

התמונות בעיצוב החדש נמצאות ב-`store/screenshots/` (איך הן נוצרות: `store/tools/README.md`).

**הפעלה:** כותבים בשורה הראשונה של `release.txt` את המילה `screenshots` ודוחפים ל-main (או מריצים ידנית: Actions ← iOS · App Store ← Run עם `screenshots` בשדה, ו-Actions ← Google Play · store images ← Run).
המצב הזה **רק** מחליף תמונות: לא בונה, לא מעלה גרסה ולא שולח לבדיקה.

- **App Store:** `asc.py screenshots` מוחק את צילומי המסך של האייפון בגרסה שנמצאת בהכנה (Prepare for Submission או Rejected) ומעלה במקומם את 6.9 ו-6.5 לפי הסדר. בגרסה שכבר באוויר אפל לא מאפשרת להחליף צילומי מסך: צריך קודם ליצור את הגרסה הבאה ב-App Store Connect, והתמונות ייצאו לאוויר יחד איתה.
- **Google Play:** `play.py listing-images` מחליף את צילומי הטלפון, ה-Feature graphic והאייקון בדף העברי. צריך את הסוד `PLAY_SERVICE_ACCOUNT_JSON` עם ההרשאה Manage store presence. גוגל בודקת שינויים בדף לפני שהם מופיעים. בלי הסוד: Play Console ← Grow users ← Store presence ← Main store listing, ומעלים את הקבצים מ-`store/screenshots/android/` ביד.

