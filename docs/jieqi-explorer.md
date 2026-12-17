# 節氣 explorer: using the 24 illustrations to browse the solar terms

Research and proposal only (2026-12-17); **direction A chosen, detailed plan in section 8**. Nothing here is implemented; no project file, asset
catalog or Swift file was touched. 建除 is out of scope. Read `docs/downloadable-assets.md` for
the art payload decision (re-encode only, no downloads).

## TL;DR
- Today the 24 terms are one flat `List` (`JieqiListView`) with a thumbnail squeezed beside three
  paragraphs of Chinese text. **There is no per-term page, no date for any term, and no way to
  link to one term**, so a widget tap lands on the top of the list whatever it shows.
- Recommended: **Design A** (season-grouped art gallery → swipeable per-term detail), shipped in
  phases, with the wheel (B) as an optional later view mode. Phase 1 is about 4–5 days and needs
  no new art and no new library API.
- The library supplies name, 節/氣, 三候, 健康提示, 時令食物, season, 月建 and ecliptic longitude.
  It has **no customs, poems or per-term trivia**; those would be new owner-authored content.

## 1. Where 節氣 and its art appear today

| Surface | What it shows | Art | Notes |
|---|---|---|---|
| Knowledge → 二十四節氣 (`KnowledgeView.swift:47`, route `.jieqiList`) | `JieqiListView`: 24 `JieqiCell` rows, scrolls to the current term, 當前 badge, "N日後" on the next one, share-card toolbar button | `Jieqi.xcassets` (1024²), `aspectFit` beside text, so tiny | Order is `Jieqi.allCases`, whose raw values **start at 春分**, not 立春. No dates. |
| 節日曆 (`UpcomingFestivalsView`) | 節氣 mixed with festivals, with dates, a 類別 filter and share-card links | none | Dates come from `SpecialDayCatalog.sources()` (right tz). Best existing source of "when". |
| 時辰 tab (`MainView`, menu bar) | One line from `jieQiDisplayText` (name or countdown) | none | Not tappable; no route to the term. |
| Share card (`ShareCardContent.swift:267`, `ShareCardViews.swift:749`) | Name, date, 候 line, health tip, art as a 448×236 pt crop (`scaledToFill`, ≈1.9:1) | `Jieqi.xcassets` by `artworkName` | Output is an image, so it cannot carry a link back. |
| iOS/Mac widgets (`JieqiWidget`, `JieqiHealthMediumView`, `SpecialDayMediumView`) | Term name, countdown, tip | **Own 400 px copies** in `ShiChen/JieqiWidget.xcassets` | Tap goes to `.jieqiList` via `AppRouter.knowledgeRoute(forWidgetKind:)`. The URL carries only `kind` and `family`, not the term. |
| watchOS | `KnowledgeView` and `JieqiListView` are compiled into the watch app; `JieqiCell` stacks 候, tip, foods and the image | the 400 px set (as of the phase 1 art work) | Complications use no URL routing (`WidgetDeepLink.swift`). |

Missing: a per-term screen; the term's start date for the user's tz setting; 三候 as three items
(`Jieqi.pentads`/`Pentad` exist but the app only prints the raw `qishierHou` string); season
grouping; a way to jump to a term from a widget, the 時辰 tab or the menu bar; any art bigger than
a thumbnail.

## 2. Data we already have (no new content needed)
From `ChineseAstrologyCalendar` (checked in `~/Documents/GitHub/ChineseAstrologyCalendar`):
`traditionallyOrderedCases` (立春 first), `traditionalOrder`, `qi` (節/氣), `season`,
`monthBranch` (月建), `celestialLongitude`, `qishierHou`, `pentads` (3 strings), `Pentad`,
`healthTip`, `seasonalFoods`, `localizedName(in:)`, `pinyin`, `slug`. `slug` equals
`Jieqi.imageName`, so the art mapping is already library-stable. `LocalizedJieqiContentProvider(
language: .es)` has hand-written Spanish tips; en/zh-Hans get the Chinese tip.
Not available: 習俗/customs, poems, regional foods, per-term trivia.

Gotchas for dates:
- Use `Calendar.solarTerm`/`TimeZone.solarTerm`. A year's 24 start days = one sweep of Jan 1–Dec 31
  with `isJieqiDay(in: .solarTerm)` + `jieqi(in: .solarTerm)`, memoised per (year, tz); calling
  `nextOccurrence(after:timeZone:)` 24× also works but rescans up to 400 days each.
- `JieqiOccurrence.startDate` keeps the *query's time of day*, not midnight. Normalise with
  `Calendar.solarTerm.startOfDay(for:)` and format with `Date.FormatStyle(timeZone: .solarTerm)`,
  or the day can print off by one for users outside UTC+8.
- Marking the active 候 with `Pentad(longitude: Date().solarLongitude)` is instant-based and can
  disagree with the day-aligned term (the whole start day belongs to the new term). Only highlight
  a 候 when its `jieqi == date.jieqiDayAligned`; otherwise highlight 初候. Astral's instants can
  also be ~12 min off, so never show a clock time.

## 3. Constraints that apply (CLAUDE.md, TRANSLATION.md, docs/)
- **Solar terms**: only `Date+Jieqi.swift` helpers (`jieqiDayAligned`, `nextJieqiDayAligned`,
  `displayedJieqi`, `jieQiDisplayText`) and the `in: .solarTerm` family; never the plain
  `jieqi`/`isJieqiDay`/`nextJieqi`. Rebuild on `useGTM8` change, day change and `scenePhase`,
  like `JieqiListView` does.
- **State**: `ObservableObject`/`@Published`/`@EnvironmentObject` only (a small
  `JieqiYearModel` is fine); `onChange` two-parameter form; `@Entry` for new environment keys.
- **Strings**: everything via `Localizable.xcstrings`, keys in Traditional Chinese, each with an
  explicit zh-Hant value (`LocalizationCatalogTests`); `Int` for numbers; names from
  `localizedName(in:)` with `\.displayLanguage` (`.glyphLanguage` for glyphs kept as Chinese).
  Branch on `displayLanguage.isChinese`: Chinese output unchanged; English/Spanish use library
  names in sentences and `GlossedText` in lists. The 候, 健康提示 and 食物 prose stays Chinese
  with `ChineseOnlyCaption` (roadmap decision, 2026-11-26). Dial glyphs are never translated.
  New glossary rows needed in `TRANSLATION.md`: 初候/二候/三候 (pentad), 月建 (month branch),
  黃經 (solar longitude), 春夏秋冬 headers (use `Season.localizedName(in:)`). Estimated 10–15 new
  keys.
- **No analytics/third-party SDKs.** No new packages. (Do not add an image-loading or charting
  dependency for the wheel; SwiftUI `Canvas`/shapes suffice.)
- **Fonts** (`docs/fonts.md`): app screens use the `bodyFont`/`title3Font` environment fonts
  (Weibei with fallback). Widgets are untouched by Phase 1 apart from the link URL, so the
  WenKai/`accessory*` rules are not affected. Never bundle Weibei.
- **Targets**: iOS and macOS share the `TianganDizhi` target. `KnowledgeView`, `KnowledgeRoute`
  and `JieqiListView` are *also* compiled into the watch app, so a new route case or destination
  must either compile on watchOS or sit behind `#if !os(watchOS)`. `WidgetDeepLink.swift` is
  compiled into every widget extension, so URL changes must stay source-compatible there.
  New files need adding to the right targets in the Xcode project (via Xcode or its MCP tools,
  not by hand-editing the pbxproj).
- **Platform needs**: iOS full. macOS: same views, pointer/keyboard friendly (arrow keys via
  `.onKeyPress`, buttons beside swipe; `TabView` is a tab strip on macOS, not pages, so use a
  snapping `ScrollView` instead); menu bar extra gets a link to the term. watchOS: list +
  simple detail only (no gallery grid, no wheel, no deep link).

## 4. Presenting the new art (sepia ink wash on kraft, 1024², square)
- **Aspect**: the art is 1:1 and busy edge to edge. Show it square (hero up to ~560 pt, then
  centred with side text on iPad/Mac via `ViewThatFits`). Do not `aspectFit` it into a text row.
- **Crops**: grid cards square with a rounded 10 pt corner and a 1 pt ink/gold stroke (as the share
  card does). Subjects often sit in the lower half (立春 fish, 冬至 deer and worm), so the share
  card's 1.9:1 `scaledToFill` crop, which drops ~47% of the height, should be checked for all 24;
  a small per-term focus point (`UnitPoint`) table is the fix if some cut the subject.
- **Text**: do not overlay white text on the pale kraft; put the name in an ink-on-paper caption
  band under the art (works in both appearances and at large Dynamic Type), or on a dark gradient
  only in the hero.
- **Dark mode**: keep the art as a "print" on a dark page: no inversion, no tint, optionally a
  slight dim (≈ -8% brightness). Add `.accessibilityIgnoresInvertColors()` so Smart Invert leaves
  it alone. Reuse `TexturedBackground` for the page.
- **Accessibility**: in grid/list the image is decorative (`accessibilityHidden`), and the card
  is one element: name, 節/氣, date, "current"/"in N days". In the detail the hero stays decorative
  and the 三候 text is the real content (Chinese, captioned). Writing 24 alt texts × 4 languages
  is possible but is ~100 strings and the scenes are hard to describe neutrally; not recommended
  unless wanted. Respect Reduce Motion for any parallax or auto-scroll.
- **Memory**: a full 1024² decode is ~4 MB; a lazy grid shows ~8 at once (fine). If
  scrolling stutters, downsample with `preparingThumbnail(of:)` and cache. A second catalog of
  smaller names can't share names with `Jieqi.xcassets` in one target.

## 5. Designs

### A. Season gallery + term detail pager (recommended)
- **Screens**: (1) *Gallery*, replacing the body of `JieqiListView`: `LazyVGrid(.adaptive(minimum:
  150))` of square art cards in traditional order (立春 first), four season sections, current term
  ringed with 當前, next term with "N日後", each card showing name and this year's date. A toolbar
  toggle keeps a plain list mode (large Dynamic Type, watch). (2) *Detail*, pushed on tap: hero
  art, name + gloss, date, 節/氣 + 月建 + 黃經, the 三候 as three rows (active one marked), 健康提示
  and 時令食物, previous/next buttons, share-card toolbar button (reuses
  `SpecialDayCardContent.make(jieqi:…)`). Horizontal swipe between terms through a snapping
  `ScrollView(.horizontal)` + `scrollTargetBehavior(.viewAligned)` with a 24-dot season-coloured
  scrubber (the 建除 pages' paged `TabView` is the pattern, but see macOS above).
- **Entry points**: Knowledge → 二十四節氣 (existing); widget tap → straight to that term; 時辰
  tab's 節氣 line → current/next term; macOS menu bar line; 節日曆 節氣 rows → term.
- **Files**: new `Tabs/Knowledge/Jieqi/JieqiGalleryView.swift`, `JieqiDetailView.swift`,
  `JieqiYear.swift` (memoised year sweep + model); edit `JieqiListView`/`JieqiCell`,
  `NavigationModels.swift` (`case jieqiDetail(Jieqi)`), `KnowledgeView.swift` (destination +
  `openPendingRoute` must accept a *stack* `[.jieqiList, .jieqiDetail(t)]`), `AppRouter.swift`,
  `WidgetDeepLink.swift` (optional `term=<slug>` query item; keep old URLs parsing),
  `JieqiWidget`/`JieqiHealthMediumView`/`SpecialDayMediumView` (pass the term),
  `MainView`/`MenuBarContentView` (link), `Localizable.xcstrings`, `TRANSLATION.md`; tests:
  `AppRouterTests`, a `WidgetDeepLink` round trip, a new `JieqiYearTests` (useGTM8 on/off, a term
  near midnight, off-by-one day), `LocalizationCatalogTests` picks up new keys.
- **Effort**: M, ~4–5 days with strings, tests, macOS keys and a small watch detail
  (`NavigationLink` + `containerBackground`). **Risks**: the order change (春分-first →
  立春-first) is visible to existing users; widget links now depend on the slug (add, never
  rename); an extra year-sweep cost on every `useGTM8` change (cache); watch target membership.

### B. 24-term year wheel
- **Screens**: a circular dial in the style of the 時辰 and 十二辟卦 dials: 24 segments with the
  Chinese glyphs on the ring (untranslated by rule), the four seasons as arcs, 節/氣 alternating,
  a sun marker at today, and the selected term's art as a circular crop in the centre; drag or tap
  to scrub, detail shown below (reuse A's detail content). Entry: a Gallery toolbar toggle or its
  own Knowledge row.
- **Files**: `JieqiWheelView.swift` (+ shared model/detail from A), same plumbing as A.
- **Effort**: L, ~+4–6 days on top of A. **Risks**: the 2026-10 resizability audit found fixed ring
  offsets break short windows (scale down like the other dials); a circular crop hides the square
  art's corners; 24 labels are too small for iPhone SE and the watch; VoiceOver needs an
  adjustable 24-step control; English/Spanish names cannot sit on the ring (centre only). Pretty,
  but it teaches structure more than it lets people read about a term.

### C. Handscroll timeline (長卷)
- **Screens**: one horizontal snapping scroll of 24 large art cards, adjacent edge to edge like a
  scroll painting, a sticky header (season, date range, today's 候), 72 small 候 ticks along the
  bottom and a mini-map scrubber; the current term is centred on open; text expands under each
  card. Watch: vertical-page `TabView`.
- **Entry/Files**: Knowledge row and widget deep link as in A; `JieqiScrollView.swift` + shared
  model. **Effort**: M, ~3–4 days. **Risks**: long tip + food text must fit under each card at
  large Dynamic Type; no structural overview (no season grouping at a glance); the 72 ticks add
  little unless each 候 has content.

## 6. Recommendation and phases
Ship **A**, borrowing C's snapping pager and scrubber for the detail, keep B as an optional view.

1. **Phase 1 (A core, ~4–5 d)**: `JieqiYear` model, gallery (list-mode fallback), detail pager,
   `.jieqiDetail` route, widget `term` link + router stack, 立春-first order, strings, tests,
   iOS + macOS. Watch: list order and a simple detail.
2. **Phase 2 (~1–2 d)**: entry points from 時辰 line, menu bar, 節日曆 rows; 候 highlighting;
   Spanish tips in the detail to match the share card; per-term crop focus if the check in §4 finds
   cut-off subjects.
3. **Phase 3 (optional)**: wheel view mode (B); a `JieqiLore` table (習俗, a poem line) authored
   and reviewed by the owner (health text was deliberately not machine-translated, so the same
   care applies); tappable 候 hotspots on the art (needs 72 hand-placed regions, only worth it
   if the art is kept).

## 7. Open questions for the owner
1. Is changing the list order to 立春-first acceptable (it matches the traditional year and the
   時辰 tab), or keep 春分-first in list mode?
2. Gallery replaces the list, or list stays as the default with the gallery as a toggle?
3. Any appetite for new content (習俗, poems)? Who writes and reviews it? Without it the detail page
   is the existing text, reorganised, plus art and dates.
4. Keep Chinese-only prose for en/zh-Hans/es with a caption (current rule), or show the Spanish
   tips in the detail since the library has them?
5. Share cards cannot link back to the app (an image; no web link or universal-link domain). Is
   a shareable URL (via `appsites`) wanted, or is "share from the detail page" enough?
6. Do you want alt text for the art in all four languages (~100 strings), or decorative art?
7. Wheel (B): wanted at all, and if so, only iPad/Mac/large iPhone?

---

# 8. Design A, detailed plan (direction chosen 2026-12-17)

Still a plan: nothing below is implemented. Ordered so each task builds and tests on its own.

## 8.1 Defaults I'm assuming for the open questions (change any of them before building)
1. Gallery and list both use **立春-first** order; the user's last choice is kept in an in-app
   `@AppStorage` key (`jieqiBrowseMode`, `grid`/`list`; default `grid`; no widget reload).
2. Prose stays Chinese with `ChineseOnlyCaption` everywhere in Phase 1 (consistent with the list
   and the 2026-11-26 decision). Spanish tips in the detail are Phase 2.
3. Art is decorative to VoiceOver; the card/page text carries the meaning. No new content (習俗,
   poems), no wheel.
4. Dates are this **calendar year's** start days (so in December the Jan/Feb terms show past
   dates, without a countdown). No "next year" rollover in the grid.

## 8.2 Data: `JieqiYear` (new, `Tabs/Knowledge/Jieqi/JieqiYear.swift`, app target only)
- `struct JieqiEntry: Hashable { let jieqi: Jieqi; let day: Date }` with `day` normalised to
  `Calendar.solarTerm.startOfDay`.
- `enum JieqiYear { static func entries(year: Int, calendar: Calendar = .solarTerm) -> [JieqiEntry] }`:
  one sweep Jan 1 → Dec 31 using `isJieqiDay(in:)` + `jieqi(in:)` with `calendar.timeZone`;
  returns 24 entries in date order (= traditional order from 小寒…; re-sorted to 立春-first
  via `Jieqi.traditionalOrder`). Pure and explicit-calendar so tests can pass any tz.
- `activePentadIndex(for:now:) -> Int?`: nil unless `jieqi == now.jieqiDayAligned`; else
  `Pentad(longitude: now.solarLongitude)`, and its `index` only if `pentad.jieqi == jieqi`,
  otherwise 0 (see the §2 gotcha).
- `final class JieqiYearModel: ObservableObject` (`@Published entries, now`): rebuilds on year change,
  `useGTM8` change, `.NSCalendarDayChanged` and `scenePhase == .active`, exactly like
  `JieqiListView` does today; exposes `current` (`now.jieqiDayAligned`), `next`
  (`now.nextJieqiDayAligned`) and `daysUntil(_:)` (via `JieqiOccurrence.days(from:calendar:)`).
  The memoised sweep is keyed by (year, tz identifier).

## 8.3 Screens
**Gallery** (replaces the body of `JieqiListView`; keep the type name so routes, the share toolbar
and the previews keep working): `ScrollViewReader` + `LazyVGrid(.adaptive(minimum: 150, maximum: 220))`
with four sections in `Jieqi.traditionallyOrderedCases` chunked by `.season`. Section headers:
`Season.localizedName(in:)` (zh: the glyph; en/es: gloss). Card = square art (`aspectRatio(1)`,
10 pt corners, 1 pt ink stroke, `.accessibilityIgnoresInvertColors()`) over a paper-coloured caption
band: name (`GlossedText` outside Chinese), date, and for the current term a 當前 capsule, for the
next one "N日後". Whole card is a `NavigationLink(value: .jieqiDetail(jieqi))` with `.buttonStyle(.plain)`
and one combined accessibility element. Opens scrolled to the current term (`proxy.scrollTo`,
anchor `.center`). Toolbar: 圖庫/列表 toggle + the existing `ShareCardToolbarItem`.
**List mode** = today's `JieqiCell` list, reordered, image fixed to a 72 pt square. **watchOS**
always uses list mode (`#if os(watchOS)`), no grid.

**Detail** (`JieqiDetailView`, `JieqiPage`): a vertical `ScrollView` per term: hero art (square,
`containerRelativeFrame`, max ~560 pt; side-by-side with the text from ~700 pt wide via
`ViewThatFits`), name + gloss, a facts row (節/氣 marker, 月建, 黃經 `%lld°`, "N/24"), the three 候 as
rows with the active one marked, 健康提示, 時令食物, the Chinese-only caption. Dark mode: art as a
print on `TexturedBackground`, no tint.
**Pager** (iOS/macOS): `ScrollView(.horizontal)` + `LazyHStack` + `scrollTargetLayout()` +
`.scrollTargetBehavior(.paging)` + `.scrollPosition(id:)` (all iOS 17 / macOS 14). A bottom
`safeAreaInset` scrubber of 24 small season-tinted capsules jumps to a term. macOS also gets
◀ ▶ toolbar buttons and `.onKeyPress(.leftArrow / .rightArrow)`. No wrap at 立春/大寒. Toolbar share
button builds `ShareCard.specialDay(.make(jieqi:startDate:daysUntil:language:))` for the visible term.
**watchOS**: `JieqiPage` alone (no pager), 400 px art as `containerBackground(for: .navigation)`,
text on top; vertical Digital Crown scroll.

## 8.4 Routing and deep links
- `NavigationModels.swift`: `case jieqiDetail(Jieqi)` (Hashable already). Destination in `KnowledgeView`
  (compiles on watch, which gets the single-page variant).
- `AppRouter`: change `pendingKnowledgeRoute: KnowledgeRoute?` to `pendingKnowledgeRoutes: [KnowledgeRoute]`;
  `openPendingRoute` becomes `navigationPath = NavigationPath(routes)`. New
  `static func knowledgeRoutes(forWidgetKind:term:) -> [KnowledgeRoute]`: Jieqi-family kinds give
  `[.jieqiList, .jieqiDetail(term)]` when a term is present, `[.jieqiList]` otherwise (old links, and
  widgets placed before this release, still land on the gallery at the current term).
- `WidgetDeepLink`: `url(kind:family:term:)` adds an optional `term=<slug>` query item; `parse`
  returns the term string too (additive, old URLs parse unchanged). `Jieqi+Image.swift` gets
  `init?(slug:)` (compiled into every target).
- Widgets: `widgetDeepLink(kind:term:)`; pass `displayedJieqi?.jieqi.slug` from `JieqiWidget`,
  `JieqiHealthWidget` and `CountDownWidget` (apply the modifier inside the entry view where the
  term is computed, not on the outer configuration). `SpecialDay` stays term-less in Phase 1.
- In-app: **do not add a second tap target to the `MainView` 節氣 line.** Another session's
  uncommitted work (`Tabs/SeasonalArtworkSheet.swift`, `MainView`) already makes that line (and the
  建除 god) open a sheet with the art, a share button and "a link to the full list in 天干地支".
  Point that link at the term (`pendingKnowledgeRoutes = [.jieqiList, .jieqiDetail(term)]`,
  `selectedTab = .knowledge`) instead of the list root. The macOS menu bar line does the same
  after `openWindow`. 節日曆 rows follow in Phase 2.

## 8.5 Strings
About 10–12 new catalog keys: 初候, 二候, 三候, 月建, 黃經, 圖庫, 列表, 上一個節氣, 下一個節氣 and the
"N/24" and "%lld°" patterns (`Int` arguments). Season headers come from the library. Add zh-Hant and
zh-Hans (reviewed, not blind OpenCC) plus en/es as `machine_translated`; add `TRANSLATION.md`
glossary rows proposed as: 初候 First Pentad / Primera pentada, 月建 Month Branch / Rama del mes,
黃經 Solar Longitude / Longitud solar (owner to confirm). Refresh with
`xcodebuild -exportLocalizations …` as in CLAUDE.md.

## 8.6 Tasks, in order
| # | Task | Est. |
|---|---|---|
| 1 | `JieqiYear` + `JieqiYearModel` + `JieqiYearTests` (see below) | 0.5 d |
| 2 | Route, `AppRouter` path change, `WidgetDeepLink` term, `Jieqi(slug:)`, updated tests | 0.5 d |
| 3 | Gallery + list mode + toggle, Knowledge entry unchanged | 1 d |
| 4 | Detail page + pager + scrubber + share button + macOS keys | 1–1.5 d |
| 5 | watchOS single-page detail and list order | 0.5 d |
| 6 | Widget URLs, retarget the art sheet's "full list" link, menu bar link | 0.5 d |
| 7 | Strings, glossary, catalog test | 0.5 d |
| 8 | Verification (below) and fix-ups | 0.5–1 d |

## 8.7 Tests and verification
- `JieqiYearTests`: 24 entries, strictly increasing days, each equal to `jieqi(in:)` switching on that
  day; 2026 spot checks (冬至 2026-12-21 in CST and in a UTC-10 tz); a term near midnight differing by
  tz; `activePentadIndex` falls back to 0 when the longitude is still the previous term's.
- `AppRouterTests`: term and no-term paths for the three widget kinds; unknown kinds unchanged.
  New `WidgetDeepLinkTests`: round trip with and without `term`; legacy URL still parses.
- `LocalizationCatalogTests` covers the new keys; `BundledArtworkTests` already pins the 24 names.
- Build: iOS, macOS and the watch scheme (CLAUDE.md commands). Look at it, don't just compile:
  light/dark, iPhone SE and 17 Pro Max, iPad (split view), a short macOS window, Dynamic Type
  XXXL, VoiceOver on a card and the scrubber, `useGTM8` flipped while open, zh-Hant/zh-Hans/en/es,
  and all 24 hero images for subjects cropped by the card/share crops.

## 8.8 Risks and coordination
- At the time of writing `ShareCardContent.swift`, `ShareCardViews.swift`, `MainView.swift` and the new
  `ShareCardPicker.swift` / `SeasonalArtworkSheet.swift` have uncommitted changes from another session
  (a 時辰-screen art sheet that overlaps this feature's entry point). Tasks 4 and 6 touch the same code.
  Start after those land, or branch from them, and reuse the sheet instead of duplicating it.
- Changing `pendingKnowledgeRoute` to an array touches every reader of it (`KnowledgeView`, tests);
  grep before editing.
- The 立春-first reorder and the new default view are visible to existing users; mention it in
  `CHANGELOG.md` and the release notes.
- Grid decode cost: if scrolling stutters on older phones, downsample with `preparingThumbnail(of:)` and
  cache, rather than adding a second catalog (names collide).
- New screenshots (gallery, detail) would be good for the store set; see the screenshot pipeline
  notes before adding scenes.

## 8.9 Files and target membership
Membership checked against `project.pbxproj` Sources phases on 2026-12-17. "App" = `TianganDizhi`
(iOS + macOS), "Watch" = `ShichenWatch Watch App`, "Widgets" = `ShiChenExtension`,
`ShichenMacWidgetExtension`, `ShichenWatchExtension`.

| File | Change | App | Watch | Widgets |
|---|---|---|---|---|
| `Tabs/Knowledge/Jieqi/JieqiYear.swift` (new: entries, pentad helper, model) | new | yes | yes (list order, 候, date on the detail) | no |
| `Tabs/Knowledge/Jieqi/JieqiGalleryView.swift` (new) | new | yes | no (`#if !os(watchOS)` not needed if it is simply not a member; list mode serves the watch) | no |
| `Tabs/Knowledge/Jieqi/JieqiPager.swift`, `JieqiScrubber.swift` (new) | new | yes | no | no |
| `Tabs/Knowledge/Jieqi/JieqiPage.swift` (new: one term's content) | new | yes | yes | no |
| `Tabs/Knowledge/JieqiListView.swift` | gallery/list switch, 立春-first | yes | yes (list only: `#if os(watchOS)`) | no |
| `Tabs/Knowledge/JieqiCell.swift` | fixed 72 pt art | yes | yes | no |
| `Navigation/NavigationModels.swift` | `.jieqiDetail(Jieqi)` | yes | yes | no |
| `Tabs/Knowledge/KnowledgeView.swift` | destination + path routing | yes | yes | no |
| `Navigation/AppRouter.swift` | `pendingKnowledgeRoutes`, `knowledgeRoutes(forWidgetKind:term:)` | yes | yes | no |
| `AppWidgetShared/WidgetDeepLink.swift` | `term` query item, additive | yes | yes | yes (all three) |
| `AppWidgetShared/Jieqi+Image.swift` | `init?(slug:)` | yes | yes | yes |
| `ShiChen/JieqiWidget.swift`, `JieqiHealthWidget.swift`, `CountDownWidget.swift` | pass the term | no | no | iOS and Mac widgets (the watch complications ignore URLs) |
| `Tabs/SeasonalArtworkSheet.swift` (other session) | retarget its "full list" link | yes | no | no |
| `MenuBarContentView.swift` | term link | macOS only | no | no |
| `AppWidgetShared/Localizable.xcstrings`, `TRANSLATION.md` | new keys, glossary | all 5 product targets (catalog) | | |
| `TianganDizhiTests/JieqiYearTests.swift`, `WidgetDeepLinkTests.swift` (new), `AppRouterTests.swift` | tests | test target | | |

Because `JieqiYear.swift` and `JieqiPage.swift` are watch members, they must not use anything
iOS/macOS-only (`.onKeyPress`, `ShareCard*`, `preparingThumbnail`); keep those in the pager and
gallery files. New files must be added to targets in Xcode (not by hand-editing the pbxproj).

---

# 9. Implementation status (2026-12-17)

Design A phase 1 is built per section 8 (commits `feat(jieqi): …` on `master`, not pushed).
Differences from the plan:
- Gallery is one `LazyVGrid` with pinned season headers (not nested grids), so `scrollTo` the
  current term works.
- 月建 shows the branch glyph, 黃經 the degree, plus a 次序 (N/24) fact; 13 new strings, not 10–12.
- Share card for a term already past this year uses its next start (the page shows this year's day).
- The `CountDownWidget` kind (`…countdown.widget`) is a 春節 countdown, not a 節氣 widget, so it passes
  no term; its routing to the 節氣 list predates this work and looks wrong (left alone).
- `SeasonalArtworkSheet`'s "full list" link now opens the term (one-line change in that
  other-session file, left uncommitted with the rest of it).
- Not done (Phase 2/3): 節日曆 rows linking to terms, Spanish tips in the page, per-term crop
  focus, wheel, lore content.
