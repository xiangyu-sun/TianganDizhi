# CLAUDE.md

TianganDizhi (天干地支) is a SwiftUI Chinese calendar/astrology app for iOS, macOS (incl. a menu
bar extra) and watchOS: 時辰 clock, 節氣/festivals, moon phase, WeatherKit sun times, 天干地支
knowledge, I Ching, charts, and many widgets. The UI is Traditional Chinese, Simplified Chinese,
English and Spanish (`docs/localization-roadmap.md`). App Store metadata lives in `fastlane/metadata`.

## Build and test
```bash
xcodebuild -scheme TianganDizhi -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild test -scheme TianganDizhi -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:TianganDizhiTests          # drop -only-testing to also run the UI tests
xcodebuild -scheme TianganDizhi -destination 'generic/platform=macOS' build
xcodebuild -scheme "ShichenWatch Watch App" -destination 'generic/platform=watchOS Simulator' build
```
- Needs the Metal Toolchain (`Utilities/TextureShaders.metal`); if the build says it's missing,
  ask the user to run `xcodebuild -downloadComponent MetalToolchain`.
- `name=` matches only the newest iOS runtime; check `xcodebuild -showdestinations` if it fails.
- Xcode Cloud builds TestFlight builds and runs the tests on machines without the source checkout:
  a test that reads repo files (`#filePath`) must be gated with `.enabled(if:)` on the file existing.
- The `TianganDizhi` scheme uses `TianganDizhi.xctestplan` (`TianganDizhiTests` + `TianganDizhiUITests`).
- Other shared schemes: `ShiChenExtension`, `ShichenWatchExtension`, `ShichenWatch Watch App (Notification)`.
- fastlane (`fastlane/Fastfile`): `ios release`, `mac release`, `ios screenshots`, `ios metadata`,
  `mac metadata`, `all_metadata`. `fastlane ios tests` runs the full suite on the newest available
  iPhone and iPad simulators; run it outside the sandbox with a UTF-8 locale (`LANG=en_US.UTF-8`).

## Targets and folders
| Target | Folder | What |
|---|---|---|
| `TianganDizhi` | `TianganDizhi/` | iOS + macOS app (iOS 17 / macOS 14 minimum) |
| `ShiChenExtension` | `ShiChen/` | iOS widgets (iOS only) |
| `ShichenMacWidgetExtension` | `ShichenMacWidget/` | macOS widgets |
| `ShichenWatch Watch App` | `ShiChenWatch Watch App/` + `TianganDizhi/Watch/` | watchOS app (watchOS 10) |
| `ShichenWatchExtension` | `ShichenWatch/` | watch complications/widgets |
| `TianganDizhiTests` / `TianganDizhiUITests` | same names | tests (XCTest + Swift Testing) |

Inside `TianganDizhi/`: `Tabs/` (`MainView` 時辰, `Knowledge/`, `Gua/`, `Chart/`, `SettingsView`),
`Navigation/` (`AppRouter`, `AppTab`, route enums), `AppWidgetShared/` (code compiled into app
and widgets: `Constants`, `FontProvider`, `SpecialDayCatalog`, `WidgetDeepLink`,
`Timeline/` schedulers), `Utilities/`,
`Date+Jieqi.swift`. Widget timeline providers are in `ShiChen/Shared/IntentTimelineProvider/`.

Core logic comes from the author's packages `ChineseAstrologyCalendar`, `Bagua`,
`JingluoShuxueCore`, `ChineseTranditionalCalendarUI`, `ChineseTranditionalMusicCore`.

## Code rules and gotchas
- **Solar terms and festivals follow the `useGTM8` setting** (節日與節氣使用東八區時間). Use the
  `Date+Jieqi.swift` helpers (`jieqiDayAligned`, `isJieqiDayAligned`, `nextJieqiDayAligned`,
  `displayedJieqi`, `jieQiDisplayText`), which pass `TimeZone.solarTerm` to the library's
  `jieqi(in:)` family. Never call the library's plain `jieqi`/`isJieqiDay`/`nextJieqi` in UI
  code (fixed to China time). Today's festival: `chineseFestival(timeZone: .solarTerm)`.
  Exception: `DaYunCalculator`/Bazi are pinned to China time on purpose.
- **Special days** (festivals, 節氣, 自訂節日) come from `SpecialDayCatalog.sources()`, shared by
  the 節日曆 screen, the festival widget and `MainView`. Use `currentOrNextSpecialDay` for
  "today / next"; the library's `nextSpecialDay` only looks after the date.
- 自訂節日 are `[CustomHoliday]` JSON under `Constants.customHolidays`, edited in
  `CustomHolidaysView` (which reloads the `SpecialDay` widget). The watch has its own app
  group, so they don't sync there.
- Lunar strings: `lunarDateWithZodiac` / `lunarDateWithZodiacGTM8` / `lunarDayText`; the
  library's `displayStringOf…` properties are deprecated.
- Settings are `@AppStorage(..., store: Constants.sharedUserDefault)` (app group
  `group.uriphium.tiangandizhi`), keys in `Constants.swift`, read where needed. No central
  settings object. Live time uses `TimelineView(.everyMinute)`.
- State uses `ObservableObject`/`@Published`/`@EnvironmentObject`; don't introduce
  `@Observable` or the `Tab` API piecemeal. `onChange` uses the two-parameter form only.
  Custom `EnvironmentValues` keys use `@Entry`.
- In `SettingsView`, reload via `settingChanged(_:_:reloadsWidgets:)`; pass
  `reloadsWidgets: false` for in-app-only settings.
- **No analytics or third-party data SDKs.** Google Analytics (Firebase) was removed in 2.84.0
  so the app can stay available in mainland China. Don't add Firebase, Google or other
  analytics/ad SDKs; the privacy manifests declare no collected data.
- **Fonts**: never bundle Weibei (activated at runtime via `WeibeiFont.activate()`); home
  screen widgets use bundled LXGW WenKai TC; `accessory*` widgets/complications use system
  text styles only. Details: `docs/fonts.md`.
- **Strings**: one catalog, `AppWidgetShared/Localizable.xcstrings`, in all 5 product targets.
  Keys are the Traditional Chinese literals (development language stays `en`), and every key
  needs an explicit zh-Hant value (`LocalizationCatalogTests`); a missing one would fall back to
  English. UI text goes through `Text("…")`/`LocalizedStringKey` or `String(localized:)`, never
  a plain `String` or `+` concatenation; pass numbers as `Int` so they can take plural variants.
  Refresh the catalog with `xcodebuild -exportLocalizations -project TianganDizhi.xcodeproj
  -localizationPath <tmp> -exportLanguage zh-Hant`, then give new keys a zh-Hant value. Library
  names (節氣, festivals, 五行 …) come from `localizedName(in:)` with `\.displayLanguage`
  (`.glyphLanguage` for terms kept as Chinese glyphs). Never translate 十二時辰頌 or the dial glyphs.
  Branch on `displayLanguage.isChinese`: Chinese keeps today's text exactly (tests pin it);
  English uses library names in sentences, `GlossedText` in lists, and Chinese prose with
  `ChineseOnlyCaption`. Functions under test take an explicit `language:` parameter.
- Shell: zsh errors on unmatched globs, so quote them (`grep --include='*.swift'`).
- Use `#if os(macOS)` / `#if os(iOS)` for platform splits; shared files compile into several
  targets, so check target membership when adding files.
- **AccentColor is the system label colour** (near-black in light, white in dark). So
  `.buttonStyle(.borderedProminent)` and `.foregroundStyle(.white)` on a `Color.accentColor` fill
  are white on white in dark mode. Use `.buttonStyle(.accentProminent)` (`AccentProminentButtonStyle`,
  `Sharing/ShareCardRenderer.swift`) and `.onAccentForeground()` (`Tabs/Knowledge/JieqiCell.swift`).
  `OnboardingView` and `JieqiCell` also compile into the watch target, which lacks the new style
  (`OnboardingView` keeps `borderedProminent` under `#if os(watchOS)`): a shared helper must live in
  a file every target that uses it compiles. Look at new UI in dark mode on a simulator before
  screenshots/TestFlight (light-mode shots hid this until a device check; fixed in 3e37d2c).
- Two-state toolbar toggles: a single icon `Button` (fixed width), not a segmented `Picker`; the
  grid/list picker in `JieqiListView` sized itself too narrow intermittently.
- The project does not use file-system-synchronized groups: a new file needs a `project.pbxproj`
  edit, so put a small helper in an existing file.

## Git and release
- Work on `master`. `release` drives the App Store build; nothing ships until it's there.
  Sync after changes land on `master`:
  `git merge-base --is-ancestor release master && git checkout release && git merge master && git push origin release && git checkout master`.
  If the ancestor check fails it isn't a fast-forward: surface it, don't force.
  Without touching the working tree (other sessions may be using it): `git push origin master:release
  && git branch -f release master`; read it back with `git rev-parse refs/heads/release` (the bare
  name `release` can be ambiguous).
- Release notes live in two trees, `fastlane/metadata` and `fastlane/fastlane/metadata_mac`; update
  both, es-MX included. Store locales after the Dec 2026 sales review: zh-Hant (primary), zh-Hans,
  en-US, es-ES, es-MX, ms (fr, id, ja, ko, ru, th, vi were cut from both trees).

## Store screenshots (`fastlane/`)
- `marketing_screenshots.py` composes captioned shots from git-ignored `captures/<locale>/` (English
  is `captures/en`, not `en-US`) into `screenshots_marketing/<locale>/` (tracked). `SHOTS` is a
  10-slot list: clock, share, widgets, widget_range, widget_tinted, lockscreen, jieqi_gallery,
  jieqi_page, festivals, bazi. Use `--only <names>` to rebuild just those; a run without it
  recomposes everything and archives replaced files to `screenshots_marketing_archive/` (tracked),
  so don't regenerate everything each time. Before composing a new slot, rename existing files
  high to low index and check unchanged shots are byte-identical to HEAD (`git diff`, `md5`).
- The last slot is the "devices montage". iPhone: the 2.86.0 live image kept byte-identical
  (`screenshots_asc_backup/<locale>/9_APP_IPHONE_67_9.png`); `devices_montage.py` draws it for iPad
  and Duo. iPad and Duo mirror the iPhone list; Duo has 9 (no Lock Screen on the Duo simulator).
- Widgets are the core of the app: never drop widget shots, and keep the live devices-montage shot.
- Simulators: don't install onto or drive the user's own booted device (e.g. an iPhone 18 Pro); boot
  a separate one (iPhone 17) and shut it down afterwards. The iOS simulator tool needs `attach` with
  the device id before `launch`.

## Deeper docs (read when relevant)
- `docs/dependencies.md`: package pins and how to ship a fix in `ChineseTranditionalCalendarUI`.
- `docs/fonts.md`: Weibei licensing, widget font rules and why.
- `docs/localization-roadmap.md`: what gets translated, phases, dependency gaps.
- `TRANSLATION.md`: glossary, tone and never-translate list. Read it before translating strings.
- `CHANGELOG.md`: user-visible changes; `PLAN_TEST_COVERAGE.md`: test-coverage plan.
- `fastlane/README.md`: lanes and metadata/screenshot tooling.
