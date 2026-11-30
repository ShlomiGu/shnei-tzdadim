# סרטון פרומו · שני צדדים

`shnei-tzdadim-reel.mp4` · 1080×1920 · 31 שניות · 30fps · מוכן לרילס, טיקטוק ושורטס.

## כיתוב לפוסט
החברות של הכלה צילמו משהו… והחתן יראה את זה רק בחופה 👀💍

שני צדדים: חבורת החתן וחבורת הכלה מצלמות כל אחת לעצמה, שולחות טיזרים מטושטשים, והכל נחשף ברגע אחד בחופה.
תייגו מישהו שמתחתן השנה 👇

#חתונה #חתונה2026 #כלה #חתן #מתחתנים #הצעתנישואין #שניצדדים

Music: "Paradise Found" Kevin MacLeod (incompetech.com) · Licensed under CC BY 4.0

## בנייה מחדש
```
S=../songs/km-paradise-found.mp3
ffmpeg -y -i $S -filter_complex "[0]atrim=0.30:4.8714,asetpts=PTS-STARTPTS[a];[0]atrim=0.30,asetpts=PTS-STARTPTS[b];[a][b]concat=n=2:v=0:a=1,atrim=0:31,afade=t=in:d=0.05,afade=t=out:st=28.6:d=2.4[o]" -map "[o]" -ar 48000 src/music.wav
cd src && node render.js full      # out.mp4
node render.js stills 1.2 13.3 30   # תמונות בדיקה
```
הפתיחה של השיר מוכפלת בשני תיבות כדי שהדרופ ינחת בדיוק על החשיפה (13.14 שניות).
