# App Store screenshot plan: 2.87.0

Goal: put the sharing feature (分享圖片 cards) and the new 二十四節氣 gallery on the product page,
and drop the reference-chart screens that tell a browser little about why to download.
Status (2026-12-17): captured on 17 Dec (iPhone 17 Pro Max and iPad Pro 13", iOS 27.3) in
zh-Hant, zh-Hans, en and es-ES, composed into `fastlane/screenshots_marketing/` (git-ignored).
**Nothing uploaded yet.** Decided with the owner: band style for all languages, Lock Screen shot
dropped for 2.87, Duo left as it is.

## 1. Audit of the current sets

Sources: `fastlane/screenshots_asc_backup/` (download of the live ASC sets, 14 Dec 2026),
`fastlane/screenshots_marketing/` (es), `fastlane/screenshots_duo/`, `fastlane/screenshots_mac/`.

Two facts frame everything below:

- **en-US shows a Chinese UI.** The en-US iPhone/iPad sets are the zh-Hant captures with English
  captions, although the app has had an English UI since 2.84. An English-speaking browser sees
  only glyphs. Recapturing in English is the biggest single win, sharing aside.
- **The en/zh composer is gone.** The live en/zh sets (device frame, red rule, subtitle line) were
  made by the Oct 2026 script that was never committed. The only reproducible pipeline is
  `fastlane/marketing_screenshots.py` (dark caption band, no frame), already used for es and Duo.
  The new en/zh sets therefore switch to the band style, which also makes all five languages
  match.

### iPhone 6.9" (APP_IPHONE_67), en-US / zh-Hant / zh-Hans, 10 shots

| # | Screen (en caption) | Verdict | Reason |
|---|---|---|---|
| 0 | Home Screen widgets ("The Chinese hour, on your Home Screen") | **Keep, recapture** (slot 3) | Strongest download reason; English widgets for en-US. |
| 1 | 時辰 clock ("Know the shichen at a glance") | **Keep, recapture** (hero) | Core screen; 2.87 adds the tappable 建除 god and 節氣 line and the share button. |
| 2 | Lock Screen ("The lunar date on your Lock Screen") | **Drop for 2.87** | Needs hand-placed Lock Screen widgets per language; the Home Screen shot carries the widget story. Re-add later (CPP A wants it). |
| 3 | 建 picture + 宜忌 ("Today's dos and don'ts") | **Replace** with the share picker (建除 card) | The share card carries the same art and 宜忌 and shows the new feature. |
| 4 | 節日曆 ("Festivals, solar terms and birthdays") | **Keep, recapture** | Concrete daily use (countdowns, lunar birthdays). |
| 5 | 節氣 text list ("24 solar terms, 72 pentads") | **Replace** with the 節氣 gallery and a term page | The list is a wall of Chinese prose; the gallery is the new visual feature. |
| 6 | Bazi ("Four Pillars in seconds") | **Keep, recapture** | High-intent search term. |
| 7 | 五行相生相克 chart ("The Five Elements in one chart") | **Drop** | Reference chart, the kind of screen the user flagged. Stays in the Duo set for now. |
| 8 | 十二辟卦 wheel, dark ("The twelve sovereign hexagrams") | **Keep as last, recapture (light)** | Distinctive visual and still searchable; moved to the end. |
| 9 | Devices montage ("iPhone, iPad, Mac and Apple Watch") | **Drop** | Built by the lost script; a montage in the band style would need new compositing for little gain. The description already says it. |

### iPad 13" (APP_IPAD_PRO_3GEN_129), en/zh, 8 shots
Same screens as iPhone 1, 3, 4, 5, 6, 7, 8, 9, same verdicts. Recapture as a mirror of the new
iPhone set.

### es-ES / es-MX (marketing_screenshots.py, 6 iPhone + 6 iPad + 6 Watch)
clock, widgets, bazi, festivals, gua: keep the screens, recapture (the clock line changed in 2.87,
and one capture day keeps dates consistent). elements: drop. Add share, gallery, term page.

### Apple Watch Ultra (6 per locale)
en/zh sets are 2023 captures (癸卯兔年, 8:23 time). Stale, but nothing about sharing applies to
the watch and the screenshot update tools below never touch the watch sets. **Stays for 2.87.0**;
refresh later from the es-ES watch capture method.

### iPhone Duo (6 per locale: clock, widgets, festivals, bazi, gua, elements)
Uploaded for 2.85.0 and carried to the 2.87.0 draft. **Stays for 2.87.0.** Optional follow-up:
replace `elements` with a `share` capture (DUO_SHOTS, one Duo capture per language); left out of
this release because each Duo language needs its own reboot and hand-placed widget page.

### Mac (APP_DESKTOP, zh-Hant only, 7 shots)
Shichen, DesktopWidgets, TwelveGods, Jieqi, Bazi, Festivals, WidgetGallery. Old but acceptable;
the Mac has the share picker too. **Stays for 2.87.0.** Follow-up: English Mac set with the share
picker and the gallery (the Mac listing has no English screenshots at all).

## 2. Proposed set (iPhone 6.9" and iPad 13", 8 shots, same order)

| Slot | Key (`SHOTS`) | Screen and state | zh-Hant | zh-Hans | en | es |
|---|---|---|---|---|---|---|
| 1 | `clock` | 時辰 tab, light, 09:41, weather and sun times loaded | 十二時辰 / 此刻一目了然 | 十二时辰 / 此刻一目了然 | Know the shichen / at a glance | La hora china, / de un vistazo |
| 2 | `share` | 時辰 tab → share button → "Choose a Card" sheet. zh: 建除 segment (god art + 宜忌). en/es: 節氣 segment (冬至 card on winter 宣紙; its text is translated, the 建除 prose is Chinese only) | 今日宜忌 / 分享成一張圖 | 今日宜忌 / 分享成一张图 | Share the day / as a picture card | Comparte el día / en una tarjeta |
| 3 | `widgets` | Home Screen page with the large 時辰 dial, small 節氣 and small 時辰 widgets (as in the Duo set), system language = capture language | 時辰節氣 / 主畫面一眼可見 | 时辰节气 / 主屏幕一眼可见 | The Chinese hour, / on your Home Screen | Siempre en tu / pantalla de inicio |
| 4 | `jieqi_gallery` | 天干地支 → 二十四節氣, gallery mode (default), scrolled to the current term (winter) | 二十四節氣 / 一節一幅畫 | 二十四节气 / 一节一幅画 | 24 solar terms, / painted by season | Los 24 términos / solares, ilustrados |
| 5 | `jieqi_page` | 冬至 page: art, start day, 三候 with the current one marked | 七十二候 / 順應四季養生 | 七十二候 / 顺应四季养生 | 72 pentads, / term by term | 72 pentadas, / término a término |
| 6 | `festivals` | 節日曆, "All" filter, upcoming 冬至, 臘八, 春節 | 節日、節氣、生日 / 一起倒數 | 节日、节气、生日 / 一起倒数 | Festivals, solar terms / and birthdays | No te pierdas / ninguna fiesta |
| 7 | `bazi` | 四柱八字推算 with birth date 26 Nov 1990 09:xx (all five elements), TZ GMT+0800 | 四柱八字 / 五行一目了然 | 四柱八字 / 五行一目了然 | Four Pillars / in seconds | Descubre tus / Cuatro Pilares |
| 8 | `gua` | 卦 → 十二辟卦 wheel, light | 十二辟卦 / 易經配月令 | 十二辟卦 / 易经配月令 | The twelve / sovereign hexagrams | Sigue el I Ching / mes a mes |

("/" is the caption's line break.) Why this order: slots 1-3 show in search results, so they
cover what the app is (the clock), what is new and shareable (a finished card), and that it lives
on the Home Screen. Slots 4-5 are the new 節氣 gallery and page. Then depth (festivals, Bazi,
hexagrams). The 72-pentad wording follows TRANSLATION.md (pentad / pentada, awaiting a native
review). The Chinese captions follow the benefit-led two-line style of the 2.83 page; the Duo set
keeps its one-line Chinese captions.

All captions were rendered at size with the updated script (iPhone and iPad, PingFang for Chinese,
SF Pro for Latin) and fit the band on two lines.

### Store locales
| Store locale | Images |
|---|---|
| zh-Hant | zh-Hant captures and captions |
| zh-Hans | zh-Hans captures and captions |
| en-US | en captures and captions |
| es-ES, es-MX | es-ES captures and captions (es-MX reuses es-ES, as now) |
| ms | No own set: falls back to the primary localization (zh-Hant). |

From 2.87.0 the store locales are zh-Hant (primary), zh-Hans, en-US, es-ES, es-MX and ms
(fr-FR, id, ja, ko, ru, th and vi were removed). The five screenshot languages plus the ms
fallback cover every store locale.

## 3. Capture steps and code changes

### Changes made (uncommitted)
- `fastlane/marketing_screenshots.py`: `LOCALES` adds en-US (→ `en`), zh-Hant, zh-Hans; `SHOTS` is
  the 8-shot list above; new captions for `share`, `jieqi_gallery`, `jieqi_page` in all four
  languages; `IPHONE_IPAD_CAPTIONS` with the two-line Chinese captions; `build()` now passes the
  language to `compose()` (before, Chinese iPhone/iPad captions would have been set in SF, which
  has no CJK glyphs) and enlarges CJK captions ×1.2. Duo (`DUO_SHOTS`, Duo captions) unchanged.
- `fastlane/screenshot_capture/MarketingCaptureTests.swift` (new, in no target): XCUITest for the
  throwaway project copy. Sets language and locale per launch, opens screens through the existing
  widget deep links (`tiangandizhi://widget?kind=Jieqi`, `…&term=dongzhi`, `kind=SpecialDay`), taps
  the share button by its localized label and picks the picker segment by index, and writes PNGs
  to `CAPTURE_DIR`. Covers all 8 shots, plus helpers for iPad Full Screen Apps and Home Screen
  widget placement. Bazi needs a copy-only patch in `BaziView.swift` (seed the birth date from
  `CAPTURE_BAZI`; described in the file header).
- `fastlane/screenshot_capture/prep_simulator.sh` (new): per simulator and language, sets the
  system language, reboots on the time zone that makes it 09:41 (`SIMCTL_CHILD_TZ`; a `TZ` in the
  test's `launchEnvironment` does not reach the app), status bar override and location.
- No app, test-target or project changes. `ScreenTests.swift` (in the shared test plan, run by
  Xcode Cloud) is untouched, so CI gains no new flaky sheet tests.

Optional app change (not made, the file holds uncommitted work): add
`.accessibilityIdentifier("shareCardButton")` to the share button in `MainView` so the capture
test need not match localized labels. Not required.

### Capture (done 17 Dec; about 2-3 h with the widget work)
1. Temporary simulators (deleted afterwards): iPhone 17 Pro Max (1320×2868) and iPad Pro 13-inch
   (2064×2752), iOS 27.3. Do not use the shared iPhone 17.
2. Copy the repo to the scratchpad; in the copy replace `TianganDizhiUITests/ScreenTests.swift`
   with `MarketingCaptureTests.swift` and apply the `BaziView.swift` patch from its header. Build
   once with `build-for-testing`, then run single tests with `test-without-building`.
3. iPad once: `testVFullScreenApps` (Settings > Multitasking > Full Screen Apps). In windowed
   mode the status bar shows "天干地支".
4. Widgets once per simulator, system language English: iPhone `testWPlaceWidgets` (large dial,
   small 節氣, small 時辰; on a fresh simulator they land on Home Screen page 2); iPad: the widgets
   land on page 1 next to the stock News/Reminders stacks, removed with `testZWidgets` steps
   (`coord=` on their delete buttons, then `Remove`).
5. Per language: `prep_simulator.sh <udid> <lang> <locale>`, install the app before granting
   location (or the alert covers the clock), then all tests into
   `fastlane/captures/<lang>/<iphone|ipad>`; `testWidgetsShot` with `HOME_PAGES` = the widget page
   (iPhone 1, iPad 0). It taps the widgets' location prompt if shown.
6. Bazi: `test7Bazi` sets 26 Nov 1990 09:30 on the simulator clock and turns on the "born in UTC+8"
   switch, giving 庚午 丁亥 乙未 辛巳 in every language.
7. Compose: `python3 fastlane/marketing_screenshots.py` (wipes and rewrites each locale folder),
   then look at every image.

## 4. Upload (only with the owner's go-ahead)

**Do not use `deliver --overwrite_screenshots`**: it deletes every set of each uploaded locale,
including `APP_IPHONE_DUO`, and the Duo sets cannot be put back with deliver. Do not run
`fastlane ios screenshots` (snapshot on iPhone 8 Plus, then uploads).

1. Back up: `fastlane deliver download_screenshots` into a fresh folder.
2. Stage one folder per display type, because `replace_screenshot_set.rb` uploads every PNG in
   `<dir>/<locale>/`:
   ```
   for t in APP_IPHONE_67 APP_IPAD_PRO_3GEN_129; do for l in en-US zh-Hant zh-Hans es-ES es-MX; do
     mkdir -p <scratch>/upload/$t/$l && cp fastlane/screenshots_marketing/$l/*_${t}_*.png <scratch>/upload/$t/$l/
   done; done
   ```
3. Replace one display type at a time, one locale first:
   ```
   ONLY=zh-Hant LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 bundle exec ruby \
     ~/.claude/skills/appstore-upload/scripts/replace_screenshot_set.rb \
     com.uriphium.TianganDizhi 2.87.0 IOS APP_IPHONE_67 <scratch>/upload/APP_IPHONE_67 8
   ```
   then `ONLY=en-US,zh-Hans,es-ES,es-MX`, then `APP_IPAD_PRO_3GEN_129` with
   `ONLY=zh-Hant,zh-Hans,en-US,es-ES,es-MX`. `ONLY` is required: without it the script also looks
   at ms, which has no files, and aborts (every localization it looks at needs 8 files). Run in the background (~1-2 min per
   set per locale). Its "others kept" line must still list `APP_IPHONE_DUO:6` and `APP_WATCH_ULTRA`.
4. Verify with `~/.claude/skills/appstore-upload/scripts/verify_screenshots.rb`: counts, order,
   `asset_delivery_state`, and that Duo and Watch sets are untouched.

### Risks
- `Deliverfile` has `skip_screenshots false` and `screenshots_path "fastlane/screenshots"` (raw
  2025 zh-Hant files and old iPhone 8 Plus captures). `fastlane ios release` runs
  `upload_to_app_store` with it, so a release run could add those to the draft. Set
  `skip_screenshots true` in the Deliverfile (or pass it in the lane) before the next release run.
- Captures depend on the real date: re-capturing after 冬至 changes the card and gallery position
  (still fine, but recapture all languages together).
- The `share` and `jieqi_page` shots in English and Spanish include Chinese prose with the
  "only in Chinese" note (health tips). Acceptable; it is honest about the app.
- iPhone and iPad captions are new wording; the Chinese ones are mine and the Spanish ones need the
  same native review as the pentad term.
- Older iPhone sizes (6.5", 5.5") are scaled from 6.9" by App Store Connect; zh-Hant may still have
  old APP_IPHONE_65/55 sets. `verify_screenshots.rb` will show them; delete them only with
  approval, or they keep showing on older devices.
- Mac and Watch stay stale (2023 watch shots in en/zh). Not a 2.87.0 blocker.

## Needed from you
- Go-ahead to upload (section 4), after looking at the contact sheet.
- Native review of the Spanish captions and the pentad term.
