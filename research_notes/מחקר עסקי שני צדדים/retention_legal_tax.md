# Long-term cost and legal/tax side of selling "keep your wedding album forever" (שני צדדים)

Research date: 2026-12-01. About 19 searches and fetches. Items marked **[unverified]** come from background knowledge and were not confirmed by a source in this session. Check them before relying on them.

## 1. Media volume per wedding (phones, sizes, counts, compression)

### Takeaway
Phone video drives storage, not photos. One minute of 4K60 HEVC is about 400 MB, which equals roughly 100-200 photos. A wedding album fed by guests could plausibly be 5-30 GB of originals if 4K video is accepted untouched. No source in this session gives typical upload counts per event. Capping or transcoding video is the main cost lever.

### Cited Findings
- iPhone 4K at 60 fps in H.265/HEVC is about 400 MB per minute. A 2026-dated guide says about 800 MB per minute; this is unexplained and may reflect a different bitrate or codec — [ios-apps-website guide](https://ios-apps-website.web.app/blog/how-much-storage-4k-video-iphone); [iMore](https://www.imore.com/how-turn-4k-video-your-iphone-6s); [VideoProc](https://videoproc.com/iphone-video-processing/iphone-video-size-per-minute.htm)
- 48MP HEIC: one guide says 25-30 MB, another says 5-10 MB; a 48MP JPEG is said to be 45-55 MB. This is a full-resolution 48MP capture (ProRAW/"48MP" mode), not the iPhone default — [iPhone 16 Pro Max storage guide](https://ios-apps-website.web.app/blog/iphone-16-pro-max-camera-storage)
- ProRes 4K60 is about 6 GB per minute. The upload path should reject it or transcode it — [same guide](https://ios-apps-website.web.app/blog/iphone-16-pro-max-camera-storage); [SanDisk](https://www.sandisk.com/en-ua/solutions/external-storage-for-prores)
- HEVC roughly halves video size compared with H.264 on iPhone — [PhoneArena](https://www.phonearena.com/news/Heres-how-much-space-Apples-new-HEVC-video-format-saves-on-an-iPhone-8_id98212)
- **[unverified]** Apple's own camera settings screen lists HEVC at about 60 MB/min for 1080p30, about 190 MB/min for 4K30 and about 440 MB/min for 4K60. A default (24MP/12MP) HEIC photo is typically about 1.5-4 MB, and a JPEG about 2-6 MB. Mid-range Android JPEGs are typically 3-8 MB.

### Inferences
- Example: 150 guests and crew, 1,500 photos at about 3 MB (about 4.5 GB), plus 60 short clips averaging 30 s in 4K30 (about 60 × 95 MB ≈ 5.7 GB), gives about 10 GB. This lines up with the ₪99.90 "+10GB" tier. If video is transcoded to 1080p HEVC at about 60 MB/min, the same clips take about 1.8 GB, so the album is about 6 GB.
- Recommended policy: keep original photos, and transcode video to 1080p (or 4K at a capped bitrate) for "forever" storage. Optionally, offer the original video only during the first year or as a download before archiving.
- With egress at $0.09/GB, a 10 GB album downloaded once costs about $0.90. Several family members downloading the full album could cost more in egress than a year of storage.

### Gaps
- No reliable published figure was found for average photo or video counts per wedding in guest-upload apps (Kululu, Wedibox, POV and similar). Measure this from the app's own telemetry.
- No source was found on what compression Kululu or competitors apply to uploads.

## 2. Storage pricing (history, outlook, cheap durable tiers, egress) and how photo services handle "forever" retention

### Takeaway
The cost per GB of raw disk fell about 87% from 2009 to 2022, and the decline is now slowing. 2026 is the first year in a long time that major low-cost object stores raised prices: B2 went from $6 to $6.95 per TB on 1 May 2026, and Wasabi to about $7.99 per TB in July 2026. A "forever" price model should not assume costs keep falling, and should budget for flat or rising $/GB. At B2 rates, 20 years of a 10 GB album costs about $17 in storage. That is affordable against roughly ₪72 net per ₪99.90 sale, but it eats a large share of the ₪59.90 tier, which nets about ₪43.

### Cited Findings
**Backblaze B2**
- B2 pay-as-you-go storage went from $6 to $6.95 per TB-month, effective 1 May 2026. API transaction fees were removed in the same change, and existing committed contracts keep their price until renewal — [Backblaze pricing update blog](https://backblaze.com/blog/backblaze-pricing-and-product-updates/); [B2 pricing page](https://www.backblaze.com/cloud-storage/pricing)
- One third-party article dates the B2 increase to March 2026, which conflicts with Backblaze's own 1 May date — [tech-insider](https://tech-insider.org/backblaze-b2-vs-wasabi-vs-s3-2026/)
- Analysis of the 2026 storage price wave (Wasabi, Backblaze and others) — [Akave blog](https://akave.com/blog/the-storage-squeeze-why-wasabi-backblaze-and-everpure-are-all-raising-prices-in-2026)

**Wasabi**
- Pay-as-you-go has a 90-day minimum storage duration; Reserved Capacity has 30 days. Data deleted early is still charged for the remaining days ("Timed Deleted Storage"), per object — [Wasabi docs](https://docs.wasabi.com/docs/how-does-wasabis-minimum-storage-duration-policy-work); [Backblaze on minimum retention fees](https://www.backblaze.com/blog/the-fine-print-how-minimum-data-retention-fees-affect-cloud-costs/)
- One source lists Wasabi at $7.99/TB-month from 1 July 2026; Wasabi's older FAQ lists $6.99 — [Akave](https://akave.com/blog/wasabi-vs-backblaze-vs-akave-backup-pricing-2026); [Wasabi FAQ](https://wasabi.com/?p=4612)

**Cloudflare R2**
- $0.015/GB-month storage, zero egress, and a 10 GB free tier. Standard storage has no minimum duration; Infrequent Access has a 30-day minimum plus retrieval fees — [Cloudflare R2](https://www.cloudflare.com/en-gb/developer-platform/products/r2/); [R2 calculator](https://r2-calculator.cloudflare.com/)

**S3 Glacier Deep Archive**
- About $0.00099/GB-month (about $12/TB-year) with a 180-day minimum. Standard restores take about 12 hours, and retrieval fees apply. These figures are from secondary sources; AWS's own Deep Archive line was not fetched — [UC Berkeley Research IT](https://docs-research-it.berkeley.edu/services/research-data/data-storage-and-backup/cloud-storage); [AWS Glacier pricing](https://aws.amazon.com/s3/glacier/pricing/)

**Supabase**
- Pro plan includes 100 GB of file storage, then $0.021/GB. Uncached egress is $0.09/GB after 250 GB. Cached egress (CDN hit) is $0.03/GB with its own 250 GB quota — [Supabase pricing](https://supabase.com/pricing.md); [Supabase changelog: 3x cheaper cached egress](https://supabase.com/changelog/38119-3x-cheaper-egress-for-cache-hits); [Supabase egress docs](https://www.supabase.com/docs/guides/platform/manage-your-usage/egress)
- The brief's figure of $0.0213/GB is close to the $0.021 on the pricing page.

**Disk price history**
- Backblaze paid more than $0.11/GB in 2009 and just under $0.03/GB in 2017; the average was $0.0144/GB in 2022 — an 87.4% fall since 2009 — [Backblaze: Hard Drive Cost Per Gigabyte](https://www.backblaze.com/blog/hard-drive-cost-per-gigabyte/)
- Backblaze's rule of thumb is a decline of about 0.5% per month, but with shocks: in the 2011 Thailand floods, the same drive's price rose 88% in two months (from $0.044 to $0.083/GB) — [Backblaze](https://www.backblaze.com/blog/hard-drive-cost-per-gigabyte/); [Farming Hard Drives](https://www.backblaze.com/blog/farming-hard-drives-2-years-and-1m-later/)
- One projection put drives at $0.01/GB by mid-2025; another source reports that the decline in HDD price per GB has ended — [TechSpot](https://www.techspot.com/news/96972-hard-drives-expected-reach-penny-gigabyte-mid-2025.html); [Guru3D](https://www.guru3d.com/story/decline-price-per-gb-for-hdds-comes-to-an-end/)

**How photo services handle retention**
- Google Photos: content may be deleted after 2+ years of inactivity, or if the account is over its storage quota. Google emails at least 3 months beforehand, and an active Google One membership exempts the account — [Google Photos help](https://support.google.com/photos/answer/10100180); [Google inactive account policy](https://blog.google/technology/safety-security/updating-our-inactive-account-policies)
- Kululu's free plan keeps uploads for 7 days. A third party lists Plus ($39) as kept 3 months and Pro ($99) as kept 1 year; this is not confirmed on Kululu's own site — [Kululu pricing](https://www.kululu.com/pricing); [knipsmig comparison](https://knipsmig.com/alternatives/kululu); [Wedibox vs Kululu](https://www.wedibox.com/compare/kululu)

### Inferences (cost model; check FX — about ₪3.6/$ assumed)
- **Net per sale** (price ÷ 1.18 × 0.85): ₪99.90 → about ₪72; ₪59.90 → about ₪43; ₪29.90 → about ₪21.5.
- **Year 1 on Supabase** for 10 GB above the included 100 GB: 10 × $0.021 × 12 ≈ $2.5 (about ₪9). This is spread across the $25 base fee until 100 GB is filled.
- **Years 2-20 on B2** for 10 GB: 10 × $0.00695 × 12 ≈ $0.83/year, so 19 years ≈ $16 (about ₪57). That is close to 80% of ₪72 net. If prices keep rising about 15% every few years, as in 2026, the total could exceed the net revenue.
- **On Deep Archive** (cold originals, with thumbnails and previews kept hot): 10 GB ≈ $0.12/year, so 20 years ≈ $2.4. Restores are slow (12 h) and carry retrieval fees, which fits "download your originals on request".
- **R2**: no egress fees, but storage costs more than twice B2. Good for the hot tier serving downloads; poor for a 20-year archive.
- The ₪59.90 "keep forever" tier looks marginal unless video is transcoded or tiered, or a per-album size cap applies (for example, "forever" covers up to X GB).
- Industry practice: Google, the strongest player, ties retention to activity or an ongoing subscription and gives notice before deletion. Single-event apps such as Kululu sell finite windows (7 days, 3 months, 1 year). A one-off payment for unlimited-time storage is unusual. The more common pattern is a long fixed term ("at least 10 years"), or "for as long as the service operates" plus a guaranteed export or download window before any shutdown.

### Gaps
- Flickr's and SmugMug's retention and inactivity policies were not checked.
- Kululu's paid retention could not be confirmed from a primary source.
- AWS's own Deep Archive price page and the current Wasabi pricing page were not fetched.

## 3. Israeli consumer law: cancellation, "forever" promises, service shutdown, and app-store refunds

### Takeaway
Remote transactions (מכר מרחוק) can generally be cancelled within 14 days, with a fee of up to 5% or ₪100, whichever is lower. However, the cancellation section (14ג(ד)) excludes "information as defined in the Computers Law", which is generally read as covering digital content. Whether an in-app storage upgrade is "information" or a "service" is legally uncertain **[unverified]**. In practice, Apple and Google handle refunds for in-app purchases. "Forever" wording creates a contractual promise and a misleading-advertising risk under section 2 of the law; get a lawyer's review.

### Cited Findings
- Remote transactions can be cancelled within 14 days. For a continuing service, cancellation is allowed even after the service has started, counting from the transaction or from receipt of the disclosure document — [Kol Zchut: cancelling an internet or phone transaction](https://www.kolzchut.org.il/he/%D7%91%D7%99%D7%98%D7%95%D7%9C_%D7%A2%D7%A1%D7%A7%D7%94_%D7%A9%D7%A0%D7%A2%D7%A9%D7%AA%D7%94_%D7%91%D7%90%D7%99%D7%A0%D7%98%D7%A8%D7%A0%D7%98_%D7%90%D7%95_%D7%91%D7%98%D7%9C%D7%A4%D7%95%D7%9F); [Kol Zchut: cancelling a distance sale](https://www.kolzchut.org.il/he/%D7%91%D7%99%D7%98%D7%95%D7%9C_%D7%A2%D7%A1%D7%A7%D7%AA_%D7%9E%D7%9B%D7%A8_%D7%9E%D7%A8%D7%97%D7%95%D7%A7)
- The cancellation fee is capped at 5% or ₪100, whichever is lower, and the refund is due within 14 days of the cancellation notice — [same Kol Zchut pages](https://www.kolzchut.org.il/he/%D7%91%D7%99%D7%98%D7%95%D7%9C_%D7%A2%D7%A1%D7%A7%D7%AA_%D7%9E%D7%9B%D7%A8_%D7%9E%D7%A8%D7%97%D7%95%D7%A7)
- New immigrants, people with disabilities and people aged 65+ get 4 months instead of 14 days when the deal involved a conversation with a representative — [Kol Zchut: cancellation by a person with a disability](https://www.kolzchut.org.il/he/ביטול_עסקה_ברוכלות_או_עסקת_מכר_מרחוק_על_ידי_אדם_עם_מוגבלות)
- Full text of the Consumer Protection Law — [Wikisource: חוק הגנת הצרכן](https://he.wikisource.org/wiki/%D7%97%D7%95%D7%A7_%D7%94%D7%92%D7%A0%D7%AA_%D7%94%D7%A6%D7%A8%D7%9B%D7%9F)
- **[unverified]** Section 14ג(ד) lists exceptions to the cancellation right, including goods made to order, perishable goods, and "מידע כהגדרתו בחוק המחשבים" (information as defined in the Computers Law). The Kol Zchut exceptions page returned 403 and could not be checked.
- **[unverified]** Under the App Store and Google Play terms, the store is the merchant of record for in-app purchases. Refund requests go through Apple (reportaproblem.apple.com) or Google (a 48-hour self-service window, then the developer or support). The developer cannot issue an IAP refund directly on iOS, but receives refund notifications (Apple's REFUND notification; Google's voided purchases API) and can revoke the entitlement.

### Inferences
- Whatever the store does, a defensible and consumer-friendly policy is to honor cancellations within 14 days of purchase. When a store refund notification arrives, revert the album to the free-tier rules.
- Wording "לתמיד" or "forever" without a definition invites claims if the service shuts down. Safer options:
  - "for as long as שני צדדים operates, and at least N years", together with
  - a contractual promise of at least 90 days' notice before any shutdown, plus a full original-quality download (ZIP or link) during that period.
- Consider a self-funded escrow: put part of each sale aside as a reserve for future storage. This also helps later if the business is sold or wound down.

### Gaps
- No Israeli ruling or Consumer Protection Authority guidance was found specifically on in-app purchases or "lifetime" cloud storage promises, or on what is owed when a service shuts down.
- The exact current wording of the exceptions in section 14ג(ד) was not confirmed.

## 4. Israeli privacy law (Amendment 13, in force 14 Aug 2025): obligations for long-term storage of photos of people

### Takeaway
Amendment 13 took effect on 14 August 2025 and aligns Israeli law more closely with GDPR. It brings large administrative fines, damages without proof of harm, and duties on management. Most private databases no longer need registration, and a DPO is required only for large-scale processing. The provisions on retention, minimization and deletion were not confirmed from primary text in this session. The practical rules are: keep only what is needed, delete free-tier originals as promised, and honor deletion requests from couples and guests.

### Cited Findings
- Approved by the Knesset on 5 August 2024; in force on 14 August 2025. It is the broadest revision of the law since 1996 and aligns definitions with GDPR, including distinctions between types of sensitive information — [RSM Israel](https://www.rsm.global/israel/he/node/228); [Meitar (PDF)](https://meitar.com/wp-content/uploads/2025/07/AMENDMENT-13-TO-THE-PRIVACY-PROTECTION-LAW-IS-ON-THE-HORIZON-HEB.pdf)
- Database registration is abolished for most private bodies; it remains for public bodies and data brokers — [RSM](https://www.rsm.global/israel/he/node/228)
- A privacy protection officer (DPO) is required for public bodies and for private organizations processing large volumes of personal data — [RSM](https://www.rsm.global/israel/he/node/228)
- Enforcement includes monetary sanctions from the Privacy Protection Authority, criminal investigation powers, court orders to stop processing or delete data, and damages without proof of harm. Management can be personally exposed for failing to oversee privacy — [RSM](https://www.rsm.global/israel/he/node/228)
- The Privacy Protection Authority distinguishes databases that must register from databases that hold sensitive information at significant scale — [gov.il: notice obligation](https://www.gov.il/he/service/notice-obligation)
- Analysis and gaps of Amendment 13 — [IDI (PDF)](https://www.idi.org.il/media/30906/reforming-privacy-law-in-israel-assessing-amendment-13-and-what-it-still-fails-to-cover.pdf)
- PPA information-lifecycle webinar (PDF) — [gov.il](https://www.gov.il/BlobFolder/guide/tool_box_first_page/he/infolifecycleWebiner.pdf)
- **[unverified]** "Information of special sensitivity" under the amendment includes biometric identifiers. Ordinary photos are not biometric data unless processed for identification, so a face-recognition "find my photos" feature would bring the album into the sensitive category.
- **[unverified]** Under the Data Security Regulations (2017), the controller must check at least once a year that the database holds no more data than its purposes need.

### Inferences
- Guests appear in photos without having agreed to "forever" storage; the couple is the contracting party. Recommended measures:
  1. Disclosure on the upload and join screen: who controls the album, how long it is kept, and how to request removal.
  2. A one-tap "remove my photo" or report flow, with deletion that reaches the B2 archive and backups within a defined time.
  3. Actually deleting free-tier originals after 7 days, as promised; keeping data beyond the stated purpose is itself a risk.
  4. If face matching is ever added, explicit opt-in and stricter security.
- Likely roles: שני צדדים is the "database controller" (בעל מאגר) for accounts and the service, while the couple decides what goes into their album. Get legal confirmation; this split affects who answers access and deletion requests.
- Supabase and Backblaze store data outside Israel. Check that the transfer-abroad rules (Privacy Regulations on transfer of data abroad) are met through each provider's DPA or SCCs **[unverified]**.

### Gaps
- No primary text on fine amounts, DPO thresholds or retention duties under Amendment 13 was retrieved. Check the IDI and Meitar PDFs or the law's text on gov.il.

## 5. Taxes for an Israeli solo developer selling through the App Store and Google Play

### Takeaway
- **VAT is the key open issue.** Google Play lists Israel as a tax-inclusive-price country but **not** as one where Google collects VAT, so the developer handles it. No Apple source confirmed that Apple collects and remits Israeli VAT; Apple's Exhibit B is the document to check.
- The ₪99.90/1.18 assumption is right if the developer, or the store, remits 18% on Israeli sales. Whether proceeds from Apple and Google (foreign companies) can be zero-rated as export of services (section 30(א)(5)) is doubtful, because the end customers are Israelis in Israel.
- The exempt-dealer (עוסק פטור) ceiling for 2026 is ₪122,833. Self-employed National Insurance is 7.7% up to ₪7,703 a month and 18% above that. The 2026 income tax brackets were widened retroactively.

### Cited Findings
**VAT and the app stores**
- Google Play lists Israel as tax-inclusive. Israel is not among the countries where Google is responsible for VAT (Albania, Georgia, Kazakhstan, Morocco, Senegal, Türkiye, and New Zealand for GST). Elsewhere, "you are responsible for determining the applicable tax rate" and for remitting it — [Google Play Console Help: tax rates](https://support.google.com/googleplay/android-developer/answer/138000?hl=en)
- Apple's 27 August 2026 notice: Israel prices were updated from 14 September 2026 only to keep equalization. Israel is not in the tax and proceeds changes (Morocco, Congo, Tanzania), and no Israel VAT is mentioned. If Israel is the base storefront, Israeli prices don't change — [Apple Developer News](https://developer.apple.com/news/?id=artln8br); [MacDailyNews](https://macdailynews.com/2026/08/27/apple-adjusts-app-store-taxes-and-prices-in-morocco-congo-tanzania-israel-and-indonesia/)
- Under Schedule 2, Apple collects and remits taxes only in the Exhibit B regions; elsewhere the developer handles it. Some versions say Apple does not collect taxes for developers based in the same country — [Apple DPLA](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/); [newly.app guide](https://newly.app/guides/sales-tax-and-vat-on-app-sales)
- An Apple exhibits PDF reportedly lists "Israel*" with a footnote that was not readable, and the PDF URL now returns 404. One commentator says the September 2026 Israel price change reflected VAT; Apple's own notice does not support that — [Appleosophy](https://appleosophy.com/2026/08/28/apple-adjusts-app-store-pricing-and-tax-collections-across-five-international-markets/); [Apple notice](https://developer.apple.com/news/?id=artln8br)
- Israel's 2016 draft bill to impose VAT on foreign digital-service providers selling to consumers — [Avalara](https://www.avalara.com/vatlive/en/vat-news/israel-vat-bill-on-foreign-digital-services.html). **[unverified]** It was never enacted; Israel has no "VAT on foreign e-services" regime equivalent to the EU's.

**Zero-rating proceeds (section 30(א)(5))**
- Section 30(א)(5) zero-rates a service to a foreign resident. It does not apply when the service is actually given, besides the foreign resident, also to an Israeli resident in Israel, unless the benefit to the Israeli is secondary or insignificant — [Bizportal](https://www.bizportal.co.il/general/news/article/252425); [Capitax](https://www.capitax.co.il/content/2/print/2174)
- Case ע"מ 15803-02-18 אפלאוז: the appeal of an app company seeking zero rate was rejected; it failed to prove its Israeli customers had paid VAT — [gov.il ruling (PDF)](https://www.gov.il/BlobFolder/legalinfo/law15803-02-18/he/LegalInformation_kesher_15803-02-18.pdf)

**Exempt dealer**
- The 2026 ceiling is ₪122,833 of annual turnover (₪120,000 in 2025). It is measured on gross receipts, not profit. The "בעל עסק זעיר" track, with a flat 30% expense deduction, has the same ceiling — [Kol Zchut: עוסק פטור](https://www.kolzchut.org.il/he/%D7%A2%D7%95%D7%A1%D7%A7_%D7%A4%D7%98%D7%95%D7%A8); [Bizportal](https://www.bizportal.co.il/guides/news/article/20039167); [gov.il: micro-business owner](https://www.gov.il/he/service/request-transfer-to-micro-business-owner)

**Income tax**
- 2026 annual brackets: 10% up to ₪84,120; 14% up to ₪120,720; 20% up to ₪228,000; 31% up to ₪301,200; 35% up to ₪560,280; 47% up to ₪721,560; 50% above that, including the surtax. They were widened by legislation at the end of March 2026, retroactive to January. A credit point is ₪242 a month (₪2,904 a year); residents get 2.25 points and women 2.75 — [jobcalc](https://jobcalc.co.il/tax-credits/income-tax-employee/2026/); [Kol Zchut: income tax brackets](https://www.kolzchut.org.il/he/%D7%9E%D7%93%D7%A8%D7%92%D7%95%D7%AA_%D7%9E%D7%A1_%D7%94%D7%9B%D7%A0%D7%A1%D7%94); [Bizportal calculator](https://www.bizportal.co.il/additives/269/income-tax-calculato.html). These are secondary sources; confirm with רשות המסים.

**National Insurance (self-employed, 2026)**
- 7.7% on income up to ₪7,703 a month (4.47% National Insurance plus 3.23% health). Above that, 18% (12.83% plus 5.17%) up to a ceiling of ₪51,910 a month. The average wage is ₪13,769 — [ביטוח לאומי: rates for the self-employed](https://www.btl.gov.il/Insurance/Rates/Pages/%d7%9c%d7%a2%d7%a6%d7%9e%d7%90%d7%99%d7%9d.aspx); [BTL 2026 advance payments (PDF)](https://www.btl.gov.il/Insurance/HozrimBituah/Hozrim/_%d7%9e%d7%a7%d7%93%d7%9e%d7%95%d7%aa_%d7%95%d7%93%d7%9e%d7%99_%d7%91%d7%99%d7%98%d7%95%d7%97_%d7%9c%d7%a2%d7%a6%d7%9e%d7%90%d7%99%d7%9d_2026__.pdf)
- Bizportal cites 5.97% as the reduced rate, which contradicts the official BTL figures; use BTL — [Bizportal](https://www.bizportal.co.il/career/news/article/20035204)
- **[unverified]** About 52% of National Insurance contributions (not the health portion) is deductible for income tax.

**Store commission and US withholding [all unverified this session]**
- Apple Small Business Program: 15% commission for developers with under $1M in proceeds in the prior calendar year (enrollment required).
- Google Play: 15% on the first $1M of earnings each year (enrollment in the service-fee program required).
- W-8BEN (individual) or W-8BEN-E: under the US-Israel tax treaty, US-source royalty withholding is reduced. Apple treats most app sales outside the US as non-US-source. For an Israeli developer selling to Israelis, US withholding should be minimal; confirm in App Store Connect's tax forms and with a CPA.

### Inferences
- **If Apple and Google do not collect Israeli VAT** (likely the case for Google, unconfirmed for Apple):
  - As an עוסק מורשה, you owe 18% on Israeli consumer sales, so the price ÷ 1.18 model is right.
  - As an עוסק פטור (under ₪122,833 turnover), you charge no VAT and keep the full amount less the store fee: ₪99.90 × 0.85 ≈ ₪85 net instead of ₪72. That is about 18% better while turnover stays below the ceiling.
  - Sales to non-Israeli customers through the store may qualify for 0% (section 30(א)(5)), but the Applaus case shows the burden of proof is on the developer. Keep per-country sales reports from App Store Connect and the Play Console.
- **If Apple does collect Israeli VAT** (that is, Israel is in Exhibit B), proceeds already arrive net of VAT. The developer must not pay VAT twice, and the ÷1.18 is already inside Apple's proceeds.
- Practical step: download the current "Exhibits to Schedule 2" PDF from App Store Connect (Agreements, Tax, and Banking) and look for Israel in Exhibit B. Ask an Israeli CPA how to report store payouts. The payer is Apple Distribution International (Ireland) or Google Commerce Ltd (Ireland), but the consumers are in Israel.
- Taxes on a ₪72 net sale for a marginal earner in the 20-31% bracket, plus 18% National Insurance above ₪7,703 a month: roughly 35-45% goes to tax and National Insurance, leaving about ₪40-47 per ₪99.90 sale before infrastructure costs. The 20-year B2 storage cost of about ₪57 (from section 2) is comparable to, and could exceed, this after-tax margin. Tiering (transcoding plus Deep Archive) or defining "forever" (for example, a minimum of 10 years with notice and export) matters for profitability.

### Gaps
- Apple's current Exhibit B list could not be fetched (the PDF returned 404), so whether Apple remits Israeli VAT is **unconfirmed**. This is the single most important item to check.
- No רשות המסים ruling or professional article was found specifically on VAT for app-store payouts to Israeli developers.
- Apple Small Business Program, Google's 15% tier and the treaty withholding rates were not re-verified from primary pages this session.
