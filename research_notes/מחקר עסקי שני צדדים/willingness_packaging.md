# Willingness to Pay and Pricing/Packaging for a Freemium Per-Wedding App (שני צדדים)

Research date: 2026-12-01. About 18 search/fetch calls. Several key sources are vendor or competitor blogs, and each is flagged where that applies.

## 1. Freemium-to-paid conversion benchmarks, and the trigger: usage limit, time limit or upfront

### Takeaway
Freemium consumer apps convert about 2% of installs to paid. Hard or upfront paywalls convert about 5x more, and a paywall shown at onboarding converts about 3.7x better than one shown later. No published data covers per-event apps specifically. For a one-time wedding app, the best evidence-backed moment to ask for money is when intent is highest: event creation (onboarding), with a strong second trigger when the quota is hit or the expiry approaches.

### Cited Findings
- Freemium median download-to-paid within 35 days: 2.1% (2026 report, using 2025 data), unchanged from 2025. Hard paywall: 10.7%, down from 12.1% in 2025. The article's text and chart caption disagree on whether this is "trial-to-paid" or "download-to-paid". — [RevenueCat, Subscription app trends & benchmarks 2026](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026)
- Revenue per install at day 60: hard paywall $3.09, freemium $0.38 (about 8x). Year-1 retention is about the same (27% vs 28%), so a hard paywall does not hurt payer quality. — [RevenueCat 2026](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026)
- 2025 report summary: hard paywall 12.1% vs freemium 2.2% download-to-paid. — [Subscription Insider on RevenueCat SOSA 2025](https://subscriptioninsider.com/article-type/news/revenuecats-state-of-subscription-apps-2025-report-ais-dominance-retention-challenges-and-the-shift-away-from-pure-subscriptions)
- Onboarding paywall: the typical app converts 0.85% of views to paid, against 0.23% for later views (about 3.7x). That is about $170 per 1,000 views at onboarding against about $40 later. Later paywalls still bring in 38% of revenue. — [Adapty, State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)
- Soft paywalls (closable) produce more immediate purchases than hard paywalls with no close button (0.75% vs 0.50%), while hard paywalls produce 48% more trial starts. — [Adapty State of Paywalls 2026, per search summary](https://adapty.io/state-of-paywalls/report/)
- Middle East and Africa (Israel is not reported separately): trial-to-paid 15.1% against 26.2% in the US. The top 10% of MEA apps reach ≥3.30% view-to-paid, against 2.75% for the typical US app. — [Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)
- One-time purchases are about 8% of revenue in Adapty's 2025 revenue breakdown. — [Adapty State of In-App Subscriptions 2025](https://adapty.io/reports/state-of-in-app-subscriptions-2025/)
- Lifetime (one-time) plans: 14% of apps offer one, and it is about 5.6% of revenue in the typical app that sells it. — [Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)
- Competitors in event photos use usage plus time limits on their free tiers. Kululu Free gives 100 uploads, is active 24h and deletes after 7 days. Plus ($39) gives 500 uploads, 1 month active and 3 months kept. Pro ($99, list price $199, promotional) gives unlimited uploads, 3 months active and 1 year kept. Wedibox Free gives 50 uploads. Wedding ($49) gives unlimited uploads plus a live slideshow, audio guestbook and website. All-in-One ($79) adds RSVP and seating. Source is a competitor-published page dated July 2026. — [Wedibox vs Kululu](https://www.wedibox.com/compare/kululu)
- Other per-event price points reported by review sites (unverified): Fotify Free/$29.99/$49.99, Wedibox $49–$89, GuestCam $49–$55+. — [Fotify blog](https://fotify.app/blog/best-wedding-photo-sharing-apps-2026/); [GuestCam](https://guestcam.co/blog/best-wedding-photo-sharing-sites)

### Inferences
- The subscription benchmarks above are the closest public data. A per-wedding purchase is a single, high-intent, time-boxed decision, which favors asking early: at event creation, or when the couple invites the crews. The "remind me later" trigger should not be the primary one.
- The current free tier (1GB plus 7 days) combines a usage paywall with a time paywall, which matches Kululu's structure (count limit plus 7-day deletion). Expiry ("your memories will be deleted in 3 days") works as a loss-aversion trigger, and it reaches the people who care most after the wedding, typically the couple.
- With about a 2% freemium baseline, freemium economics only work if each wedding brings in many users (both crews and guests). The "anyone can pay for the whole wedding" design increases the number of potential payers per event, which is the right lever.
- In USD terms, the international range for a full wedding package is $39–$99 (about ₪140–₪360). The current ₪99.90 full package sits at or below the bottom of that range.

### Gaps
- I found no public conversion data for per-event or wedding apps, and no head-to-head data comparing one-time and subscription conversion.
- I found no study that directly compares usage-quota and expiry paywalls. The comparison above is inferred.

## 2. Number of tiers, decoy/anchor effects, and simplification

### Takeaway
The evidence for "three tiers is magic" is weak. The decoy effect is real in the lab but replicates poorly in realistic settings, and large datasets show conversion is similar whether there are 2 or 7 tiers. The defensible guidance is to show one to two clear options up front and keep upgrades for later. Clarity of what you get matters more than how many tiers there are.

### Cited Findings
- Ariely's Economist example: web $59, print $125, print+web $125. With the decoy, 84% picked the bundle; without it, 68% picked web-only. The test used about 100 students. — [Phys.org](https://phys.org/news/2019-02-decoy-effect.pdf); [Decoy effect summary](https://www.cognitionandculture.net/wp-content/uploads/Decoy-effect-Wikipedia.pdf)
- The Economist never ran a controlled test itself. Large replication efforts reportedly failed to find the decoy effect under realistic conditions. The source is a secondary blog and does not name the papers. — [Atticus Li, replication crisis: decoy effect](https://atticusli.com/replication-crisis/decoy-effect-asymmetric-dominance/)
- Paddle/ProfitWell analysis (>1,500 subscription companies, about 3M transactions): conversion rates are "remarkably similar" with 2 tiers or 7. It recommends 1–3 tiers on the pricing page plus an upgrade path. This is quoted from search-result summaries; the primary page could not be fetched. — [Paddle, tiered pricing model](https://paddle.com/blog/the-tiered-pricing-model/)
- Adapty: 62% of paywalls show two plans. Adding more products won only 53% of A/B tests, which is close to a coin flip. — [Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)
- Adapty: price tests improve LTV in 46% of cases but improve conversion in only 28%. This suggests raising prices often increases revenue even when conversion does not rise. — [Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)
- Anecdotal case: going from three to two tiers with clear caps and a higher entry price raised trial-to-paid from 1.0–1.5% to 2.8%. This is one case with confounded changes. — [Freemius blog](https://freemius.com/blog/micro-saas-pricing-pages-that-convert/)
- Widely repeated claims that "moving from 5+ to 3 tiers gives a 15–30% lift" (attributed to Price Intelligently) appear only in secondary blogs, and their figures are inconsistent. — [SaaStock](https://saastock.com/blog/the-saas-pricing-trap-when-too-many-tiers-kill-conversions); [Monetizely](https://www.getmonetizely.com/articles/the-paradox-of-choice-how-many-pricing-options-is-too-many)
- Discount depth: discounts up to 30% keep about 90% of revenue. Discounts above 60% keep about 46%. A second-chance paywall after the user closes the first converts at 0.88x, with a typical 38% discount. — [Adapty State of Paywalls 2026](https://adapty.io/state-of-paywalls/report/)
- Competitors use two to three paid tiers and anchor with a crossed-out list price (Kululu Pro $99, "list $199"). — [Wedibox vs Kululu](https://www.wedibox.com/compare/kululu)

### Inferences
- The current lineup has three separate offers (full ₪99.90, keep-forever ₪59.90, +5GB ₪29.90) that can be combined. That creates combinatorial confusion ("do I need both?"). A cleaner structure would put one hero pass on the main paywall and leave add-ons for later, when needed.
- The ₪59.90 keep-forever offer already acts as an anchor or decoy against ₪99.90. On its own, a decoy should not be relied on to lift revenue, given the replication evidence.
- Because price tests lift LTV more often than conversion, testing a higher hero price (for example ₪129–₪149) is likely to be worth doing, especially when the payer can split the cost.

### Gaps
- I could not reach the primary Paddle/ProfitWell or Price Intelligently studies. I found no consumer-app study (as opposed to SaaS) on tier count for one-time purchases.

## 3. Israeli price sensitivity, psychological price points, wedding-gift anchors and group chip-in

### Takeaway
An Israeli wedding costs about ₪100–150K. Guests give ₪300–₪1,000+ per check, and close friends give ₪700–1,000. A ₪100–₪150 app purchase is a fraction of a single guest's gift and well below what a magnet station costs (about ₪1,000–₪2,500). Friends commonly pool money for gifts at about ₪100–₪150 per person. The current price level is therefore low relative to its anchors, and a group or escorts purchase is culturally natural.

### Cited Findings
- Wedding gift norms: ₪200–250 is now considered low and does not cover the meal. Army or work friends give ₪300–350. Very close friends give ₪700–1,000. The article is undated. — [Israel Hayom](https://www.israelhayom.co.il/article/389413?amp=1)
- September 2025 social-media debate: some feel uncomfortable giving less than ₪700, and ₪555 is called "stingy" today. Meal prices in the north are ₪350–400. — [Walla Finance](https://finance.walla.co.il/item/3777805)
- Cost of a wedding in 2025: most couples pay ₪100K+. A mid-budget wedding in the centre costs about ₪117K; the north, south and Jerusalem are about 10% lower. A venue producer quotes ₪300–600 per head. — [N12 / mako data](https://www.mako.co.il/news-specials/data_n12/Article-d63f6b035bc1791026.htm)
- Per-guest meal prices in 2025: ₪170–240 in the south, ₪180–250 in the north, ₪290–500 in the centre. About 67% of the budget goes to the venue and meals. — [JPost brandblend 2025 (sponsored content)](https://jpost.com/brandblend/trends-design-and-costs-everything-you-need-to-know-about-weddings-in-2025-821785)
- A typical wedding has about 300 guests and costs ₪100–150K overall. — [mako](https://www.mako.co.il/finances-consumer/Article-c6a598f37a21c51006.htm)
- Funding: couples combine parental help, savings and loans repaid from the gifts. No quantitative split was found. — [Calcalist](https://www.calcalist.co.il/articles/0,7340,L-3748928,00.html)
- Magnet photo station (the closest analog for a "wedding extra"): ₪1,000–2,500 per event, ₪1,500–2,500 for a 300–500 guest wedding. Midrag's June 2025 user-reported average is about ₪1,558 (range ₪990–₪1,980). Add-ons: extra staff ₪300–400, overtime ₪100–300 per hour, designed frames about ₪400. — [Midrag magnet prices](https://www.midrag.co.il/Content/Price/6520)
- Group gifts among friends: pooling into one envelope at about ₪100–150 per person is described as reasonable (anecdotal forum). — [INN forum](https://www.inn.co.il/forum/t647935)
- Bridesmaid (מלווה) costs for preparations "can add up to several hundred shekels". — [Kipa](https://www.kipa.co.il/יחסים/חתונה/1137033-0)
- 55% of Israelis said wedding gifts burden them financially. This is a 2016 figure and dated. — [Walla Finance](https://finance.walla.co.il/item/2637906)

### Inferences
- ₪99.90 is about one-third of a single acquaintance's gift and about 6% of a magnet station. There is headroom for a ₪129–₪149 hero price, especially when it is framed as a group gift from the crew ("₪20 each from 6 friends").
- Israeli retail commonly uses the .90 ending (₪99.90, ₪59.90). Keeping .90 is consistent with local norms, but App Store tiers decide the final available points (see Q6). Crossing ₪100 to ₪149.90 is a visible jump, so if the price goes above ₪100 it should be justified with a group-split message.
- Group payment is culturally established for gifts and bridesmaid expenses, which supports positioning the purchase as "המתנה של החבר'ה" (a gift from the crew) to the couple.

### Gaps
- I found no rigorous Israeli study of psychological price endings (.90 vs .99 vs round) or price-threshold elasticity in ILS for apps.
- I found no data on how much Israelis typically pay for digital wedding extras (apps, websites, digital invitations). Midrag lists physical services only.
- I found no quantitative survey of parental share of wedding costs.

## 4. Who decides and pays, and gifting as a motive

### Takeaway
No direct data exists on who buys wedding tech. Indirect evidence suggests the couple controls the budget, which is often subsidised by parents and repaid from gifts. Friends and bridesmaids regularly spend money around the wedding and pool gifts. A gifting frame plus "anyone can pay" reaches the groups with spare goodwill budget: escorts and close friends.

### Cited Findings
- Couples fund weddings through parental help, savings and loans repaid with gift money. — [Calcalist](https://www.calcalist.co.il/articles/0,7340,L-3748928,00.html)
- Bridesmaids absorb preparation costs of "several hundred shekels". The guide suggests the bride can fold these costs into the wedding budget or excuse bridesmaids from a gift. — [Kipa](https://www.kipa.co.il/יחסים/חתונה/1137033-0)
- Bachelorette parties are often organised "בכוחות משותפים" (with pooled resources). — [ynet](https://www.ynet.co.il/articles/0,7340,L-3320583,00.html)
- Pooled envelope gifts among friend groups are common. — [INN forum](https://www.inn.co.il/forum/t647935)

### Inferences
- There are probably two buying personas. One is the couple, who buys at setup or before the photos expire; loss aversion motivates them, and they value memories kept forever. The other is the crew (escorts and friends), who buys during the event; gifting, fun and social status motivate them.
- Paywall copy should name the gift explicitly: "Give the couple the full package — from the groom's crew". Showing who paid ("Package unlocked by the bride's crew 💛") is a public social reward that could also drive competitive gifting between the two sides, which fits the app's two-sides concept.

### Gaps
- I found no Israeli or international survey on who pays for wedding apps or digital services.

## 5. Upsells and B2B channels

### Takeaway
Event-photo competitors bundle a live slideshow or photo wall, guestbooks (audio and video), unlimited uploads, longer retention, moderation, and branding or watermark removal into higher tiers. B2B is sold as a monthly subscription by number of active events, with white-label on custom plans. The physical magnet station (about ₪1,500) is the main Israeli analog for live printing at an event.

### Cited Findings
- Wedibox's $49 tier adds unlimited uploads, a live slideshow, an audio guestbook and a website. The $79 tier adds RSVP, a seating chart and registry links. Kululu tiers differ by upload count, upload window and retention, plus moderation in Pro. — [Wedibox vs Kululu](https://www.wedibox.com/compare/kululu)
- Kululu for Businesses (planners, venues, photographers), billed monthly by active events: Starter $99/mo for up to 3 events; Growth $149/mo for up to 5 events, adding automatic watermark and logo; Scale $249/mo for up to 10 events, adding lead-gen forms, photo-wall embeds and sponsored ads; Custom adds full white-label and custom domains. That works out to about $25–$33 per event wholesale. — [Kululu Businesses](https://www.kululu.com/businesses)
- Magnet station market in Israel: ₪990–₪2,500 per wedding. — [Midrag](https://www.midrag.co.il/Content/Price/6520)
- Kululu positions the live photo wall as a core feature. — [Wedibox vs Kululu](https://www.wedibox.com/compare/kululu)

### Inferences
- Upsell candidates, ranked by fit with the "two sides" concept: (1) an auto-generated recap or "reveal" highlight video, which is the natural emotional peak after the chuppah; (2) a live screen or projector at the venue, which DJs and venues could resell; (3) a printed album or magnets via a partner; (4) branding removal and a custom intro for B2B.
- B2B benchmark: about $25–33 (about ₪90–₪120) per event wholesale at Kululu's volume tiers. This suggests a wholesale price for Israeli halls, DJs or photographers of about ₪50–₪80 per event, or a revenue share. That figure is an inference; no Israeli data was found.

### Gaps
- I found no data on take-rates for recap videos or printed albums in event apps, and no revenue-share terms for affiliates (Kululu's affiliate terms are not public).
- I found no Israeli B2B pricing for digital wedding services.

## 6. Apple/Google in-app purchase considerations

### Takeaway
A per-wedding purchase that unlocks a shared server-side entitlement should be a consumable, or a non-consumable keyed per event on the server. Non-consumables are tied to the Apple ID and can be shared through Family Sharing with up to 5 family members, which does not map to "this wedding". Refund requests on any product type can trigger an App Store CONSUMPTION_REQUEST that the developer should answer within 12 hours. Israeli storefront prices changed again with the September 2026 VAT update.

### Cited Findings
- Non-consumable in-app purchases can be shared with up to five additional family members. — [Apple HIG, In-app purchase](https://developer-mdn.apple.com/design/human-interface-guidelines/technologies/in-app-purchase/introduction)
- The App Store sends CONSUMPTION_REQUEST when a customer requests a refund for any product type (consumable, non-consumable, non-renewing, auto-renewable). The developer should respond within 12 hours with consumption info. The older v1 docs say consumables and subscriptions only. — [Apple, Send Consumption Information](https://developer.apple.com/documentation/appstoreserverapi/send-consumption-information.md); [v1](https://developer.apple.com/documentation/appstoreserverapi/send-consumption-information-v1.md)
- Refund notifications are delivered for consumables, non-consumables and non-renewing subscriptions. — [WWDC20 session 10661](https://developer.apple.com/videos/play/wwdc2020/10661/)
- In August 2026 Apple announced tax and price updates for the Israel storefront, among others, effective September 14, 2026, reflecting new VAT rates. If Israel is the base storefront, local prices stay the same and other storefronts adjust. Auto-renewable subscriptions do not change. — [9to5Mac, 27 Aug 2026](https://9to5mac.com/2026/08/27/apple-announces-app-store-price-changes-in-four-countries/); [MacDailyNews](https://macdailynews.com/2026/08/27/apple-adjusts-app-store-taxes-and-prices-in-morocco-congo-tanzania-israel-and-indonesia/)
- Historically, Apple has raised Israeli app prices when the USD moved (base point ₪3.50 to ₪3.90). — [JPost](https://www.jpost.com/Business-and-Innovation/Tech/Apple-raises-Israel-app-prices-as-US-dollar-appreciates-442525)
- Involuntary billing-failure churn is 31% on Google Play against 14% on the App Store. This applies to subscriptions and matters less for one-time purchases. — [RevenueCat 2026](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026)

### Inferences
- For the app's "anyone pays, applies to the whole wedding" model, a consumable (or a per-event server entitlement) avoids Family Sharing leakage and supports buying again for a second wedding. The app should not rely on StoreKit "restore purchases" for per-wedding access.
- Choose the Israel storefront as the base country when setting prices, so ₪ prices stay exactly at the chosen points (for example ₪99.90) and do not drift with USD or VAT changes.
- Refund risk: after the wedding, a payer might request a refund once the photos are downloaded. Answering CONSUMPTION_REQUEST with "content delivered/consumed" helps Apple make its decision.

### Gaps
- I could not retrieve Apple's official ILS price-point table. Whether exact points such as ₪99.90, ₪129.90 and ₪149.90 exist must be checked in App Store Connect under Pricing and Availability.
- Israel's current VAT rate was not confirmed by a source fetched here. It rose to 18% in January 2025 per general knowledge, and the September 2026 Apple update implies a further change; verify this.
- Google Play ILS price rules were not researched.
