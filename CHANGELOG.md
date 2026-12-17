# Changelog

## [2.87.0]

### New Feature
- **二十四節氣 gallery** — the solar terms are now a gallery of their illustrations grouped by
  season, starting at 立春, with a switch back to the list. Each term has its own page: start
  day (in the 東八區 setting), 節/氣, 月建, 黃經, the three 候 with the current one marked,
  the health tip and seasonal foods. Swipe through all 24 terms; on the Mac use the arrow keys.
- Tapping a 節氣 widget or the Mac menu bar's 節氣 line opens that term's page.

### Sharing
- The 時辰 screen's share sheet has a style picker: choose the 今日, 建除 or 節氣 card and
  see it as it will be posted. The 建除 card carries the day's god with its art, meaning
  and 宜忌.
- Tapping the day's 建除 god or the 節氣 line on the 時辰 screen opens its picture, with a
  share button and a link to the full list.

## [2.86.0]

### New Feature
- **Custom holiday reminders** — choose a local notification on the day, one hour before,
  or one day before. Up to four upcoming yearly occurrences are queued, and reminders follow
  the calendar's local / 東八區 setting.
- **StandBy 時辰 widget** — a small widget built for StandBy on a charging iPhone.
- **Seasonal share cards** — shared pictures now sit on 宣紙 with paper grain and fibres,
  ink-wash mountains and a motif for the season by the 節氣 (willow, lotus, moon and geese,
  plum blossom; red-and-gold paper for 春節 and 元宵), inside a gold 回紋 frame with a
  朱印 seal. The motif fades behind text so cards stay easy to read.
- Apple Watch: the 時辰 screen shows the next 時辰 and a live countdown to it.

### Performance and Fixes
- The 時辰 screen updates at 刻 boundaries instead of every minute.
- Concurrent location requests share one Core Location update and overlapping weather fetches
  share one WeatherKit request.
- Solar-term, 建除神 and 六十甲子 reference views refresh their current-day highlights after
  the calendar day changes or the app returns to the foreground.
- Custom holiday rows use distinct identities even when two holidays share a name.

## [2.85.1]

### Layout
- iPhone Duo: the 時辰 tab keeps room at the top (the status bar moves into the side rail
  there), and in short windows the dial shrinks instead of the date and weather lines being
  squeezed or cut off. Also fixes the small date header on short iPhones.
- Simplified Chinese: the 節氣, festival and special-day widgets wrote dates with Traditional
  characters (12月7日週一); they now follow the display language (12月7日 周一).
- English: the 五行相生相克 screen's title is now "Five Phase Cycles", which fits the
  navigation bar.
- Apple Watch (reported on Series 11 42mm): the 時辰 screen's centre text no longer runs
  into the dial's glyphs. In English the date sits on one line with the moon as an icon,
  so the dial keeps its full size, and the organ name ("Triple Burner") sits under the dial.
- Apple Watch complications: the corner complication's lunar day is no longer cut to "…";
  the English rectangular complication puts the hour, date and 節氣/god on their own lines
  instead of overflowing; the 時辰 stack keeps each English organ name inside its column.

## [2.85.0]

### Sharing
- Share as an image (分享圖片): picture cards for today's 時辰 with lunar date, 建除, 節氣 or
  festival, 星宿 and 宜忌 (時辰 tab); a festival or 節氣 (節日曆 and 節氣 lists); and this
  month's 辟卦 (陰曆 and 陽曆十二辟卦). Cards follow the display language and carry the
  App Store link. iPhone, iPad and Mac.
- Settings has 在 App Store 評分 and 分享此 App rows.

### Ratings
- The review request now uses Apple's built-in prompt instead of the `AppStoreReviewPrompt`
  package: it asks after at least 5 launches and 3 days, never over onboarding, and at most
  once per version.

### Marketing material (repo only)
- iPhone Duo App Store screenshots (`fastlane/marketing_screenshots.py --duo`, output in
  `fastlane/screenshots_duo/`, uploaded separately: fastlane deliver has no Duo slot).
- `docs/marketing-plan.md`, a Lunar New Year 2027 In-App Event plan with event images
  (`docs/in-app-events.md`, `fastlane/creative_assets/events/`), Custom Product Page briefs
  and a press kit (`docs/presskit/`).

## [2.84.0]

### Privacy
- Removed Google Analytics (Firebase). The app no longer includes any third-party analytics
  SDK and collects no usage data; the 允許匿名使用統計 switch is gone from Settings › Privacy,
  and its leftover local preferences are deleted on first launch.
- The privacy manifest now declares no collected data.

## [2.83.1]

### Fixes
- The Apple Watch widget extension crashed on launch, taking its complications with it
  (since 2.82.0). The widget's suggestion text was passed as a localized `Text` with an
  argument, which WidgetKit can't read back; it now passes a resolved `String`.

## [2.83.0]

### Spanish
- The app, widgets and watch app are available in Spanish; pick Español in Settings › Language.
  Returning users who were kept in Traditional Chinese stay there until they choose another.
  Solar-term health tips, almanac guidance and other classical prose stay in Chinese, except
  the solar-term and festival notes in the festival calendar and its widget.
- The App Store listing is available in Spanish (Spain and Mexico).

### Fixes
- Outside Chinese, custom days showed Gregorian months as "M05" instead of the month name.
- Outside Traditional Chinese, custom days were labelled 自訂 in the festival calendar and
  widget; the label now follows the display language.
- Mac widgets can now read the app's settings, such as the language, custom days and display
  options (the widget extension was missing the shared app group).
- Settings › Privacy now links to the privacy policy.
- The Chinese location permission prompt now says what location is used for (local weather,
  sunrise and sunset, and moon information in the app and widgets), as the English one does.

### Package Updates
- `ChineseAstrologyCalendar` 4.4.1, `Bagua` 1.2.0 and `JingluoShuxueCore` 1.3.0, plus
  `ChineseTranditionalCalendarUI` 1.1.1 and `ChineseTranditionalMusicCore` 1.1.0 (branch
  pins). All five add Spanish support; CalendarUI 1.1.1 shortens the Spanish labels in the
  calendar's day cells.

## [2.58.0 – 2.81.0]

Changes from releases that did not get their own sections.

### Package Updates
- Moved to `ChineseAstrologyCalendar` 4.1 (from a pre-3.0 `master` commit), `Bagua` 1.1.0 and
  `JingluoShuxueCore` 1.2.0, all pinned by version. `ChineseTranditionalCalendarUI` and
  `ChineseTranditionalMusicCore` now require the calendar by version too.

### Behaviour Changes
- **Solar terms land on the right day.** Terms that begin in the afternoon (China time) were
  shown a day late by the old library; they now appear on the day they begin.
- **The 東八區 setting covers solar terms.** With 節日與節氣使用東八區時間 on, solar terms and
  today's festival use China's calendar day; off (default), the device's.
- **Calendar month names** — the month grid shows 冬月/臘月 instead of 十一月/十二月, and 閏
  (was the simplified 闰) for leap months.
- **大運 start age** — follows the corrected solar-term dates, so it can be one year lower for
  births shortly before an afternoon 節.

### Fixes
- **Resizable windows** — the 時辰 clock no longer collapses when an iPad window is short: the
  screen keeps the clock legible and scrolls below 600pt instead of squeezing it. The 八卦,
  十二辟卦 (both) dials and the 五行 circle scale down when their area is smaller than their fixed
  ring offsets need, instead of pushing the inner ring through the centre or clipping nodes.
  Layouts at normal sizes are unchanged.
- **Jieqi solar-term display** — the small Jieqi widget, the medium 節氣養生 widget, the main screen, and the menu bar now agree on which solar term to show. On a term's start day they name the term that has begun (e.g. 小暑); on every other day they count down to the next term (e.g. 十五日後大暑). Previously a term-start day could show the previous or next term because the widgets read the instant-sensitive `jieqi`/`nextJieqi` package APIs from their midnight-seeded timelines; all reads are now day-aligned via `endOfLocalDay`, and `displayedJieqi` keeps each widget's term name, health tip, and background image in step with its title.

## [2.56.0] — 2026-06-15

### New Screens
- **DizhiRelationshipView** — Shows 六冲, 六合, 三合, 六害 relationships for each Earth Branch (地支). Accessible from the Earth Branch knowledge section.
- **BaziView** — Four Pillars of Destiny (四柱八字) calculator. Enter a birth date and time to compute year/month/day/hour pillars, element balance bars, dominant element, missing elements, and beneficial element.
- **UpcomingFestivalsView** — Lists all traditional Chinese festivals sorted by next occurrence. Respects GMT+8 / local timezone setting.
- **NayinListView** — All 30 Five-Element Overtones (六十納音) with their Ganzhi pairs, displayed as a scrollable list.
- **FangweiView** — Five Directions (五方) compass drawn with a polar layout, plus a detail list of each direction's associated Wuxing element, Tiangan stems, and Dizhi branches.

### Enhancements to Existing Views
- **MainView** — Today's traditional Chinese festival name now displayed below the Jieqi line when a festival falls on the current day.
- **JieqiCell** — Each solar term cell now shows `healthTip` and `seasonalFoods` from the updated ChineseAstrologyCalendar API.
- **JiaziView** — Each Ganzhi in the 60-cycle table now shows its Nayin (納音) name as a secondary label.
- **DizhiListView** — Added "Relationships" display mode with navigation links to DizhiRelationshipView.
- **KnowledgeView** — Added navigation entries for: 地支沖合害, 四柱八字推算, 節日曆, 六十納音.
- **ChartListView** — Added navigation entry for: 五方.

### Package Updates
- Updated `ChineseAstrologyCalendar` dependency; fixed all breaking enum renames across main app and transitive dependencies (`Bagua`, `JingluoShuxueCore`, `ChineseTranditionalMusicCore`):
  - `Wuxing`: `.jin→.metal`, `.mu→.wood`, `.shui→.water`, `.huo→.fire`, `.tu→.earth`
  - `Day`: Chinese names → `.day1`–`.day30`
  - `ChineseMoonPhase`: Chinese character names → English names
  - `TwelveGods`: `.jian→.establish`
  - `Jieqi`: `.bailu→.whiteDew`

### Performance
- **Single DateProvider instance** — `DateProvider` is now created once as `@StateObject` in `TianganDizhiApp` and injected via `@EnvironmentObject`. Previously two independent instances existed (one in the app, one in `MainView`), causing two parallel 1-second timers and redundant re-renders.
- **Smart timer filtering** — `DateProvider` timer fires every second but only publishes when the minute changes (shichen/ke granularity), eliminating unnecessary view updates every second.
- **Cached heavy date computations** — `DayConverter.find(day:month:inNextYears:)` and Spring Festival title string are now cached in `@State` properties in `MainView` and only rebuilt on appear or when `useGTM8` changes, not on every timer tick.
- **Eliminated duplicate `LunarMansion` computation** — `LunarMansion.lunarMansion(date:)` was called twice per render; now computed once as a local `let` binding.
- **Removed no-op `withAnimation` wrappers** — `withAnimation { ViewBuilder }` was wrapping view builder closures (not state mutations), which had no effect and was removed.
- **Consolidated duplicate `scenePhase` handlers** — two identical `.onChange(of: scenePhase)` observers existed inside if/else branches; collapsed into one.

### Bug Fixes
- **`WeatherData.shared` lifecycle** — Changed from `@StateObject` (ownership) to `@ObservedObject` (observation of existing singleton) in `MainView`, `MenuBarContentView`, `ExtraLargeWidgetView`, and `MediumWidgetView`. Using `@StateObject` with a singleton causes it to be re-initialized on first render rather than observing the shared instance.
- **`WatchStackView` container background** — Was calling `.containerBackground(for: .widget)` directly, bypassing the `#available` safety wrapper. Now uses the shared `containerBackgroundForWidget` modifier.
- **macOS Settings button** — "Open Settings" in the menu bar extra previously posted `NSNotification.Name("ShowSettings")` with no observer. Now calls `NSApp.sendAction(Selector("showSettingsWindow:"), ...)` which correctly opens the SwiftUI Settings scene.
- **`NSApplication.activate(ignoringOtherApps:)` deprecation** — Replaced with `NSApplication.activate()` (macOS 14+ API) in `MenuBarContentView`.
- **Weather attribution link** — Replaced `Text(...).onTapGesture { UIApplication.shared.open(...) }` with `Link(...)` for correct semantic behaviour and accessibility.

### Accessibility
- **`CircularContainerView`** — Added `.accessibilityElement(children: .ignore)`, `.accessibilityLabel` with current shichen and hour, `.accessibilityAddTraits(.updatesFrequently)`. Decorative stroke circle marked `.accessibilityHidden(true)`.
- **`MainView` shichen block** — Inner `VStack` (ke count + alias + organ) grouped with `.accessibilityElement(children: .combine)`, labelled with shichen name, ke, and organ reference. Marked `.updatesFrequently`.
- **`MainView` stellar mansion row** — `HStack` grouped with `.accessibilityElement(children: .combine)` and explicit label using full Chinese punctuation.
- **`JieqiCell`** — Decorative solar-term image marked `.accessibilityHidden(true)`; cell grouped with `.accessibilityElement(children: .combine)` and a composed label of name, type (節/氣), and description.
- **`TwelveGodsListView`** — Background images marked `.accessibilityHidden(true)`; `TwelveGodCell` grouped and labelled with god name, meaning, auspicious, and inauspicious text.
- **`WuxingView`** — Each element row grouped with `.accessibilityElement(children: .combine)` so VoiceOver reads the full row as one unit.
- **`MoonInformationView`** — Moon phase SF Symbol marked `.accessibilityHidden(true)`; whole view grouped with `.accessibilityElement(children: .combine)`.

### Contrast / Color
- **Wuxing Metal (金)** — Pure white `(1, 1, 1)` → silver-gray `(0.75, 0.75, 0.80)` for visible contrast on light backgrounds.
- **Wuxing Water (水)** — Pure black `(0, 0, 0)` → dark navy `(0.10, 0.12, 0.35)` for visible contrast on dark backgrounds.
- **Wuxing Earth (土)** — Bright yellow `#FFCC00` (~1.5:1 contrast) → deep amber-gold `(0.80, 0.55, 0.0)` for improved legibility.

### Code Quality
- **State management** — `@State var date: Date` changed to `let date: Date` in `RetangularWidgetView`, `CircularWidgetView`, `InlineWidgetView`, `CornerView`; `@State var wetherData` and `@State var info` changed to `let` in `WatchMainView`, `SunInformationView`, `MoonInformationView` — these are injected values, never mutated by the view.
- **`BaguaView.viewData`** — Changed from `@State var viewData` to `let viewData` (injected, not mutated).
- **`rotationOn` visibility** — `@State var rotationOn` made `@State private var rotationOn` in `BaguaView`, `ShierPiguaView`, and `YangliShierPiguaView`.
- **`.foregroundColor()` → `.foregroundStyle()`** — Migrated all 59 usages across 23 files to the non-deprecated API.
- **`PreviewProvider` → `#Preview` macro** — Migrated all 47 files from the legacy `PreviewProvider` protocol to the `#Preview` macro introduced in Xcode 15 / Swift 5.9.
