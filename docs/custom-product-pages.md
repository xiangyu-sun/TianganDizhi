# Custom Product Pages

Three Custom Product Page (CPP) briefs for TianganDizhi. Nothing has been created in App Store
Connect. A CPP is an extra version of the product page with its own URL: different promotional
text, screenshots and app previews, localizable, and usable as the landing page of an Apple Ads
campaign. It does not change the default page or its search ranking, and the page's name,
subtitle, description and keywords stay the same.

Constraints to design inside (App Store Connect; check the live limits before entering):
promotional text 170 characters, up to 10 screenshots per device size and up to 3 app previews,
each page localizable, up to 70 pages per app. Screenshots must be real UI and the claims must
match the app (Guideline 2.3). No prices, no "best", no other platforms' names. CPPs go through
review, and since the header and search images became
creative assets, each CPP needs its own header image (one image can't be in two review
submissions at once, see `docs/in-app-events.md` and the app-store-creative-assets skill).

The app collects no analytics (2.84.0), so measure each page only with Apple's App Analytics
(impressions, product page views, downloads by page) and Apple Ads reports.

## Screenshot inventory (what exists)

| Set | Where | What |
|---|---|---|
| zh-Hant raw, iPhone 6.5" | `fastlane/screenshots/zh-Hant/N_APP_IPHONE_65_N.png` (N 0-9; 0, 4 and 5 are 1242x2688, the rest 1284x2778) | 2025 captures, no captions. 0 Home Screen: large dial and 時辰 widgets. 1 Home Screen: medium widget, small time and 節氣 (小暑) widgets. 2 Lock Screen widgets. 3 widget gallery ("Add Widget"). 4 時辰 clock main screen (dial, centre shows the organ, e.g. 三焦). 5 節氣 list with illustrations (春分, 清明, 穀雨…). 6 六十甲子 chart. 7 十二辟卦 wheel. 8 large dial widget on the Home Screen. 9 Home Screen with the 春節倒數 widget (reads 距離癸卯兔年: out of date). |
| zh-Hant raw, iPad and Watch | same folder, `_APP_IPAD_PRO_129_` / `_APP_IPAD_PRO_3GEN_129_` / `_APP_WATCH_ULTRA_` | Same screens on iPad; watch dial and branch screens |
| es-ES / es-MX marketing, iPhone 6.9" | `fastlane/screenshots_marketing/es-ES/N_APP_IPHONE_67_N.png` | Captioned (Spanish), 1320x2868: 0 clock, 1 widgets, 2 Bazi (Cuatro Pilares), 3 festival calendar, 4 12 hexagrams, 5 Five Elements (generation and control) |
| Mac | `fastlane/screenshots_mac/zh-Hant/` | 01_Shichen, 02_DesktopWidgets, 03_TwelveGods, 04_Jieqi, 05_Bazi, 06_Festivals, 07_WidgetGallery |
| Creative assets | `fastlane/creative_assets/` | header 21:9 and a search image per locale (Home Screen widgets theme) |
| Event art | `fastlane/creative_assets/events/lny2027/` | Lunar New Year event images (see `docs/in-app-events.md`) |

Only Spanish has captioned screenshots from the current pipeline
(`fastlane/marketing_screenshots.py`); the zh-Hant, zh-Hans and en-US captioned sets from Oct 2026
were never committed. The CPP sets for those locales therefore need captured and captioned shots
either way (the zh-Hant raw files are uncaptioned 2025 captures).

The deep links below use the scheme the app registers (`tiangandizhi`) and the existing widget
route (`tiangandizhi://widget?kind=<widget kind>&family=<label>`, handled in
`TianganDizhiApp.handleDeepLink`, mapped by `AppRouter`). A CPP deep link is optional; check
that App Store Connect offers the field for this app and test the link before use.

## CPP A: Widgets, at a glance

- **Audience**: people searching for a Chinese calendar or 農民曆 widget, Lock Screen and Apple
  Watch complications, and a 時辰 clock; also the Apple Ads audience for "chinese calendar
  widget", "lunar calendar widget", "農曆 小工具".
- **Promise**: the Chinese hour, solar term and lunar date without opening the app (the same
  promise as the current search image and the first screenshot).
- **Promotional text** (limit 170; verified):
  - zh-Hant (59): 把時辰、節氣和農曆放上主畫面、鎖定畫面與 Apple Watch，一眼看懂此刻；輕點小工具，直達節氣、節日與宜忌詳情。
  - zh-Hans (57): 把时辰、节气和农历放上主屏幕、锁屏与 Apple Watch，一眼看懂此刻；轻点小组件，直达节气、节日与宜忌详情。
  - en-US (166): See the Chinese hour, solar term and lunar date on your Home Screen, Lock Screen and Apple Watch. Tap a widget to jump to its solar term, festival or almanac details.
- **Deep link**: `tiangandizhi://widget?kind=ShiChen&family=cppWidgets`, which opens the 時辰 tab
  (the default for the time widgets).
- **Screenshots, in order** (zh-Hant raw, iPhone 6.5"; es-ES marketing in brackets):
  1. `0_APP_IPHONE_65_0.png`: large dial and 時辰 widgets on the Home Screen (hero) [`1_APP_IPHONE_67_1.png`]
  2. `2_APP_IPHONE_65_2.png`: Lock Screen widgets
  3. `1_APP_IPHONE_65_1.png`: medium, small and 節氣 widgets side by side
  4. `3_APP_IPHONE_65_3.png`: the widget gallery, to show how many widgets there are
  5. `8_APP_IPHONE_65_8.png`: the large dial widget
  6. `4_APP_IPHONE_65_4.png`: the clock app, the screen a tap opens [`0_APP_IPHONE_67_0.png`]
  Watch: `2_APP_WATCH_ULTRA_2.png` and `6_APP_WATCH_ULTRA_6.png` for the Apple Watch slots. Mac:
  `02_DesktopWidgets.png` and `07_WidgetGallery.png`.
- **New screenshots needed**: (a) captioned zh-Hant, zh-Hans and en-US versions (captions
  lead with the benefit, about five words, e.g. 時辰節氣，主畫面一眼可見); (b) a current Home
  Screen with the 春節倒數 and 節日 widgets (the old 9th capture shows 癸卯兔年); (c) the
  Lock Screen with the new accessory widgets; (d) the macOS menu bar line. Capture with a clean
  status bar (9:41) as in `fastlane/marketing_screenshots.py`.
- **Header / search image**: reuse the existing set (same theme) but make a separate copy for
  the CPP, because one image can't sit in two review submissions.

## CPP B: Meridian clock and solar-term wellness (子午流注 · 經絡 · 節氣養生)

- **Audience**: people into traditional Chinese medicine and 養生 routines: searches such as
  "子午流注", "經絡", "節氣養生", "TCM clock", "meridian clock". Also acupuncture and tai chi
  learners.
- **Promise**: see which organ and meridian is in season each 時辰, and a daily solar-term
  wellness tip, on the Home Screen. Present as cultural reference. No medical claims, no cures
  and no results: App Review rejects those, and the app's own health tips are classical prose.
- **Promotional text** (limit 170; verified):
  - zh-Hant (50): 跟著時辰與節氣調養：子午流注看每個時辰當令的臟腑，節氣養生小工具每日提示。傳統文化參考，非醫療建議。
  - zh-Hans (50): 跟着时辰与节气调养：子午流注看每个时辰当令的脏腑，节气养生小组件每日提示。传统文化参考，非医疗建议。
  - en-US (151): Follow the meridian organ clock (子午流注) and seasonal solar-term wellness tips from traditional Chinese medicine. Cultural reference, not medical advice.
- **Deep link**: `tiangandizhi://widget?kind=JieqiHealth&family=cppHealth`, which opens 天干地支 ›
  節氣 (`jieqiList`). There is no route to the 十二時辰 detail where the meridians are
  (see Gaps).
- **Screenshots, in order**:
  1. `4_APP_IPHONE_65_4.png`: the clock, with the organ named in the dial's centre (人定 · 三焦);
     recaption it for this page, e.g. "Which organ is on duty now" [`0_APP_IPHONE_67_0.png`]
  2. a 節氣養生 widget on the Home Screen (new, see below)
  3. `5_APP_IPHONE_65_5.png`: the 節氣 list with the seasonal illustrations (春分, 清明, 穀雨)
  4. `5_APP_IPHONE_67_5.png` (es-ES marketing): Five Elements, generation and control
  5. `6_APP_IPHONE_65_6.png`: 六十甲子 chart, as a "depth" shot (optional; drop if the page
     should stay narrow)
  6. Mac `04_Jieqi.png` for the Mac slot.
- **New screenshots needed**: the meridian view (the 十二時辰 detail with each hour's organ
  and meridian, from the 天干地支 tab); the 節氣養生 widget (`JieqiHealth`, medium) on the Home
  Screen; the 節氣 health tips screen; a Lock Screen with the organ shown. Captions in zh-Hant,
  zh-Hans and en-US; classical prose stays Chinese (as the English UI does), so use
  `ChineseOnlyCaption` style wording in English captions.
- **Review risk**: keep every caption descriptive ("traditional", "reference"); avoid "heal",
  "cure", "treat", "improve your health".

## CPP C: I Ching and Bazi (易經 · 八字 · 六十四卦)

- **Audience**: people into divination and metaphysics: searches such as "八字", "四柱",
  "易經", "六十四卦", "bazi calculator", "i ching hexagrams", "five elements".
- **Promise**: the full 64 hexagrams and both Bagua arrangements, and a Four Pillars calculator
  with Da Yun, with the Five Elements balance, in one app that is also the 時辰 clock.
- **Promotional text** (limit 170; verified):
  - zh-Hant (44): 六十四卦、十二辟卦與先天後天八卦完整呈現；輸入出生時間推算四柱八字與大運，並看五行平衡。
  - zh-Hans (44): 六十四卦、十二辟卦与先天后天八卦完整呈现；输入出生时间推算四柱八字与大运，并看五行平衡。
  - en-US (161): All 64 hexagrams, the 12 monthly hexagrams and both Bagua arrangements, plus a Four Pillars (Bazi) calculator with Da Yun luck periods and Five Elements balance.
- **Deep link**: none that fits. The router can open the 卦 tab (`AppTab.gua`) and Bazi
  (`KnowledgeRoute.bazi`), but only a widget kind can trigger it today, and no widget maps to
  them. Leave the CPP deep link empty until a route exists (see Gaps).
- **Screenshots, in order**:
  1. `2_APP_IPHONE_67_2.png` (es-ES marketing layout): Four Pillars with the Five Elements balance
  2. `4_APP_IPHONE_67_4.png`: the 12 monthly hexagrams
  3. `5_APP_IPHONE_67_5.png`: Five Elements, generation and control
  4. `7_APP_IPHONE_65_7.png` (zh-Hant raw): 十二辟卦 wheel
  5. `6_APP_IPHONE_65_6.png`: 六十甲子
  6. `4_APP_IPHONE_65_4.png`: the clock, to tie the page back to the 時辰 hook
  Mac: `05_Bazi.png`, `03_TwelveGods.png`.
- **New screenshots needed**: captioned zh-Hant, zh-Hans and en-US versions of the Bazi,
  hexagram and elements screens (only the Spanish set is captioned); the 64-hexagram and
  Bagua (先天/後天) screens, which no existing set has; a Bazi screen with a neutral sample
  birth date. A Bazi screen must not show anyone's real birth data (the Spanish set uses a
  sample, 26 Nov 1990, 09:xx).
- **Review risk**: present it as traditional culture and a calculator; no predictions
  ("will", "your fortune") in captions.

## Gaps and follow-ups

- **Deep links**: only widget-kind links exist. There is no link to the 卦 tab, Bazi, the 十二時辰
  / meridian detail, or a festival. A small `tiangandizhi://open?tab=…&route=…` handler in
  `handleDeepLink` (reusing `AppTab` and `KnowledgeRoute`) would give CPP B, CPP C and the
  Lunar New Year event proper landings. App code, so outside this stream.
- **Captures**: the zh-Hant, zh-Hans and en-US captioned sets are missing (see above), and the
  Meridian, hexagram, Bagua and 節氣養生 screens have no capture anywhere in the repo.
- **Per-page header and search images** are not made yet (each CPP needs its own; generate
  with `fastlane/creative_assets.py` after each page's theme and screenshots are settled).
- **Apple Ads / keywords**: link each page to the matching keyword group in Apple Ads; if
  Ads are not used, share the page URL on the support site only.
