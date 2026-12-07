# In-App Events

Plan for App Store In-App Events. Nothing here has been created in App Store Connect; this is
the brief to enter by hand (or via the API) once the owner approves.

Apple's rules used below (developer.apple.com/app-store/in-app-events/, checked Dec 2026): up to
15 approved and 10 published events at a time; an event lasts at most 31 days; it can be promoted
up to 14 days before it starts; events are reviewed independently of an app version; name 30,
short description 50, long description 120 characters; card image 16:9, details image 9:16;
avoid text and logos in the art, no borders or gradients (the App Store adds its own); the deep
link may be a universal link (recommended) or a custom URL.

## Event 1: Lunar New Year 2027

春節 is 2027-02-06 (正月初一, 丁未羊年, Year of the Goat). Dates are the 東八區 calendar days, as the
app's 節日曆 shows them with 節日與節氣使用東八區時間 on; they were checked against Foundation's
Chinese calendar:

| Day | 農曆 | Gregorian |
|---|---|---|
| 臘八 | 臘月初八 | Fri 2027-01-15 (before the window) |
| 小年 (the app uses 臘月廿三, the northern date) | 臘月廿三 | Sat 2027-01-30 |
| 除夕 | 臘月廿九 (臘月 has 29 days in 2027) | Fri 2027-02-05 |
| 春節 | 正月初一 | Sat 2027-02-06 |
| 元宵節 | 正月十五 | Sat 2027-02-20 |

### Setup

| Field | Value |
|---|---|
| Reference name | Lunar New Year 2027 |
| Badge | **Special Event**. It is a limited-time seasonal event that fits no other badge. Not "Major Update": that needs a significant new feature, and nothing new ships with it. |
| Event purpose | Appropriate for all users (it re-engages users who already have the 春節 widgets and attracts people searching for Lunar New Year). |
| Access | Public event |
| Priority | Normal. High priority only if we ask for featuring. |
| Territories | All (the app is sold worldwide, including mainland China). |
| Primary localization | zh-Hant, then the others below. |
| Event start | **Sat 2027-01-23 00:00**, UTC+8. That is the Saturday a week before 小年 (臘月十六), so the countdown has a lead-in. |
| Event end | **Sat 2027-02-20 23:59**, UTC+8, the end of 元宵. The window is 28 days, inside the 31-day cap. |
| Publish (appears on the App Store, "promotion start") | **Sat 2027-01-09 00:00**, UTC+8: the earliest allowed, 14 days before the start. Users can tap "Notify me" until the event starts. |
| Per-region times | Not needed. One UTC+8 start and end keeps the festival dates right for the Chinese-speaking audience. |
| Deep link | `tiangandizhi://widget?kind=SpecialDay&family=appStoreEvent` (see below) |

### Latest date to submit for review

Apple publishes no review time for events, and the page above gives no lead time to submit. The
numbers come from Apple's 14-day promotion window plus the usual advice (third-party guides say
at least 7 days before the publish date, and Apple's App Review page is reported to say 90% of
submissions are reviewed in under 48 hours; neither is an Apple promise for events):

- Publish date 2027-01-09, minus 7 days: **submit no later than Sat 2027-01-02**. That is the
  hard deadline for the card to be live for the full 14-day lead-in.
- **Recommended: submit by Fri 2026-12-18.** It is 3 weeks before the publish date, before the
  Christmas/New Year slowdown, and leaves two weeks to fix and resubmit if the event or its
  images are rejected.
- The absolute floor, to be approved before the event starts at all, is about 2027-01-19 (4
  days before 2027-01-23). The card would then not be promoted ahead of time.
- If the event is rejected after 2027-01-02, edit and resubmit; a start date that has passed
  while in review fails the submission, so move the dates rather than resubmit late.

Images and copy can't change after approval without another review, so the captures (below) must
be final before submitting.

### Deep link target

Existing routes (read from `TianganDizhiApp.handleDeepLink`, `WidgetDeepLink` and `AppRouter`):

- The app registers one custom scheme, `tiangandizhi` (Info.plist `CFBundleURLTypes`).
- `tiangandizhi://widget?kind=SpecialDay&family=…` selects the 天干地支 tab and opens
  **節日曆** (`KnowledgeRoute.upcomingFestivals`). That is the screen the festival widget opens.
  `family` is free text (`parse` accepts any value; the app has no analytics, so it is only a
  label). `appStoreEvent` is used so the source is obvious in the URL.
- During the window 小年 (Jan 30), 春節 (Feb 6) and 元宵節 (Feb 20) sit among the first rows,
  with the days left; 節氣 (大寒, 立春, 雨水) are listed too. There is no tap-through to a
  festival detail.

Gaps (any fix is app code, so it has to ship in a build before the event starts, and it is
outside this stream):

1. **No dedicated event route.** The link reuses the widget route, so it lands on the 節日曆 list,
   not on 春節. A route such as `tiangandizhi://festival/springFestival` (with a detail screen,
   or the list scrolled to that row) would be a better landing. The countdown widget
   (`com.uriphium.tinagandizhi.countdown.widget`) opens 節氣 (`jieqiList`), not 節日曆, so it is
   not the right kind for this link.
2. **Custom URL, not a universal link.** Apple recommends a universal link. The app has no
   Associated Domains entitlement, so only the custom scheme works. Apple allows it; test the
   link by pasting it into Notes and tapping it on a device with the build installed.
3. **No 除夕 entry.** The library's festival list (`ChineseFestival`) has 臘八, 小年, 春節 and
   元宵 but no 除夕, so the copy does not claim it.
4. **Out-of-date builds.** On a build without `handleDeepLink`, "Open" just launches the app.
   Acceptable. The widget route is already in the current code (2.84.0), so no new build is needed for this link as it stands.

### Copy

Source of truth: `fastlane/creative_assets/events/lny2027/copy.json`. Check the limits with
`python3 fastlane/creative_assets/events/check_event_copy.py` (counts Unicode characters after
NFC normalisation). Result: every field passes.

| Locale | Name (≤30) | Short description (≤50) | Long description (≤120) |
|---|---|---|---|
| zh-Hant | 2027 農曆新年 (9) | 迎接丁未羊年，倒數春節 (11) | 從小年到元宵節，用節日曆與倒數小工具掌握農曆新年的每個節日，迎接丁未羊年。 (37) |
| zh-Hans | 2027 农历新年 (9) | 迎接丁未羊年，倒数春节 (11) | 从小年到元宵节，用节日历与倒数小组件掌握农历新年的每个节日，迎接丁未羊年。 (37) |
| en-US | Lunar New Year 2027 (19) | Count down to the Year of the Goat (34) | Follow Little New Year to the Lantern Festival with the festival calendar and countdown widget. (95) |
| ja | 2027年 旧正月・春節 (12) | 丁未（ひつじ年）の春節までカウントダウン (20) | 小年から元宵節まで、節日カレンダーとカウントダウンウィジェットで旧正月の流れをチェック。 (44) |
| ko | 2027 음력 설 · 춘절 (14) | 정미년 춘절까지 카운트다운 (14) | 샤오녠부터 정월대보름까지, 명절 달력과 카운트다운 위젯으로 음력 설 일정을 확인하세요. (48) |
| vi | Tết Âm lịch 2027 (16) | Đếm ngược đến Tết năm Đinh Mùi (30) | Theo dõi từ Tiểu niên đến Tết Nguyên tiêu với lịch lễ hội và tiện ích đếm ngược. (80) |
| es-ES | Año Nuevo Chino 2027 (20) | Cuenta atrás al Año de la Cabra (31) | Sigue desde el Pequeño Año Nuevo hasta el Festival de los Faroles con el calendario y el widget. (96) |
| fr-FR | Nouvel An chinois 2027 (22) | Compte à rebours vers l’année de la Chèvre (42) | Suivez du Petit Nouvel An à la fête des Lanternes avec le calendrier des fêtes et le widget. (92) |

Notes:

- Every claim is a shipping feature: the 節日曆 (with 小年, 春節, 元宵節 and their countdowns) and the
  春節倒數 / 節日 widgets. No prices, no superlatives, no app promotion in the description.
- The names follow each locale's existing store metadata: 春節 (ja), 춘절 (ko), Tết (vi), Año
  Nuevo Chino (es), Nouvel An chinois (fr). The in-app UI language is only zh, en and es, so in
  ja, ko, vi and fr the event leads users into an app that shows Chinese or English; that is the
  same as the store listing for those locales. Drop those four if that is a concern; the primary
  localization covers everyone else.
- The Korean 샤오녠 transliterates 小年 on purpose: 작은설 means something else in Korea. Have a
  native speaker read the ko, vi, es and fr lines before submitting.
- The Chinese long description is short on purpose (37 of 120); room is left to add the dates
  (2027-02-06) if wanted.

### Images

Built by `python3 fastlane/creative_assets/events/make_lny2027.py` (also writes the contact
sheets), into `fastlane/creative_assets/events/lny2027/<locale>/`:

- `event_card_1920x1080.png` (16:9) and `event_details_1080x1920.png` (9:16), RGB PNG, no alpha.
- Locales: zh-Hant, zh-Hans, en-US, ja, ko, vi, es-ES, fr-FR, plus `_notext/` (no text at all).
- Art: flat festive red (no gradient, no border), thin gold rings echoing the 時辰 dial with 12
  dots, three real captures from the shipping app (時辰 clock, Home Screen widgets, 節氣 list) in
  generic phone frames, a few gold dots. The only text is one small outlined tag
  (歲次丁未 / 岁次丁未 / Year of the Goat / …) near the top, in the system font (no Weibei).
  The event name, the app name and any logo are left out, as Apple asks.
- The bottom of both images is calm: the App Store draws its badge, name, description and Open
  button over the lower part (the details page text covers roughly the bottom 40%). The
  phones bleed off the bottom of the card on purpose. Apple gives no exact safe-area numbers,
  so check both images in App Store Connect's event preview before submitting. If the tag is
  covered or looks wrong in any locale, upload `_notext/` for that locale.
- The two images share colours and motifs, as Apple recommends for continuity.

**These images are layout proofs, not final.** They use the existing 2025 captures
(`fastlane/screenshots/zh-Hant`), so the phones read 乙巳蛇年六月初二 and "26 June 2025", under a
tag that says 歲次丁未. That contradicts the event on a close look (Guideline 2.3, accurate
metadata). Before submitting:

1. Capture fresh screens with the device date set to about 2027-01-30 to 2027-02-03 (turn
   off Settings › General › Date & Time › Set Automatically). The simulator can't change its
   date, only its time zone, so use a device. Wanted: the 時辰 clock (shows 臘月 and the year),
   the 節日曆 scrolled to 小年, 春節 and 元宵節, and the Home Screen with the 春節倒數 widget
   showing "距離丁未羊年…". The red-background option (Settings › 春節氣氛組件設置 › 組件紅底) would
   match the art well.
2. Drop them into `fastlane/screenshots/zh-Hant` (or point `SHOTS` in `make_lny2027.py` at the
   new folder, and swap `clock_app`, `home_widgets` and `jieqi_list`), then re-run the script.
3. The old capture of the countdown widget (`9_APP_IPHONE_65_9.png`) reads 距離癸卯兔年, a
   year that has passed; it is not used.

### Upload (automated)

`fastlane ios app_event dir:lny2027` reads `event.json` (setup), `copy.json` (text) and the
`<locale>/` images in `fastlane/creative_assets/events/lny2027/`, validates limits, image sizes and
dates, and prints what it would change. It is read-only until `apply:true`, which creates or
updates the event as a **draft** (found by reference name; text and images are only touched when
they differ). `submit:true` also submits it for review, and refuses if another review submission
is open. Run `ruby fastlane/app_event.rb <dir>` directly for the same flags (`--apply`,
`--submit`). Still check the event preview in App Store Connect before submitting.

Status (2026-12-07): draft created in App Store Connect, event id **6844056674**, state DRAFT,
Special Event, 175 territories, 8 localizations, all 16 images delivered. The images are still the
2025 layout proofs: replace them and re-run with `apply:true` before submitting.

### Upload checklist (by hand, if the lane can't be used)

1. App Store Connect › the app › Distribution › In-App Events › + Create.
2. Enter the reference name, badge, purpose, access, dates, territories and the deep link.
3. Add the localizations above (name, short and long description, card and details images).
4. Check the event preview on the product page and on Today, then Submit for review. Do not
   submit without the owner's go-ahead.
5. Afterwards record what landed (event id, state, dates) here.
