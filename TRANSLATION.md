# Translation guidance

Read this before translating or editing strings in `TianganDizhi/AppWidgetShared/Localizable.xcstrings`,
`TianganDizhi/InfoPlist.xcstrings`, `ShiChen/InfoPlist.xcstrings` or `ShiChen/ShiChen.xcstrings`.
How the catalog works (Chinese keys, `en` development language, zh-Hant values, `displayLanguage`
branches) is in `CLAUDE.md` and `docs/localization-roadmap.md`.

Shipping languages: zh-Hant, zh-Hans, en, es.

## Audience and tone
People interested in the traditional Chinese calendar: 時辰, 節氣, 天干地支, 五行, 八卦. Calm,
reference-book tone. Short labels, no marketing voice, no exclamation marks.

- Chinese is the source of truth. zh-Hant and zh-Hans keep today's text exactly (tests pin it).
- zh-Hans uses mainland vocabulary (自定义, 信息, 保存, 小组件), not only character conversion.
- English and Spanish name the concept in the language and keep the Chinese glyph next to it in
  lists (`GlossedText`). Running prose that only exists in Chinese stays Chinese with
  `ChineseOnlyCaption`; don't translate it.

## Glossary (use exactly these)
Library terms (節氣, festivals, 五行, stems, branches, hexagrams) come from the packages'
`localizedName(in:)`, not the catalog. Match them when a term appears inside a catalog sentence.

| Chinese | English | Spanish | Note |
|---|---|---|---|
| 時辰 | shichen | Shichen | English loanword, like "qi": capitalized in titles and labels, lowercase in running text. Gloss it once in descriptions: "shichen (double hours)". |
| 十二時辰 | 12 Double Hours | 12 horas dobles | Widget gallery name only, where the plain-English name helps people browsing. |
| 刻 | Quarter | Cuarto | A quarter hour within a 時辰. |
| 節氣 | solar term(s) | término(s) | "Solar Terms" in titles. |
| 候 (初候, 二候, 三候) | pentad (First, Second, Third Pentad) | pentada (Primera, Segunda, Tercera pentada) | A solar term has three 候 of about five days; 七十二候 = 72 pentads. Added 2026-12-17 with the 節氣 pages; wording awaits a native review. |
| 月建 | Month Branch | Rama del mes | The earthly branch of the solar month a term falls in. Same note. |
| 黃經 | Solar Longitude | Longitud solar | The sun's ecliptic longitude at which a term begins (315° for 立春). Same note. |
| 五行 | Five Phases | Cinco Elementos | One of them is a "phase" ("wood phase"), never "element". Attributive: "Five Phase Balance". |
| 天干 / 地支 | Heavenly Stems / Earthly Branches | Troncos Celestiales / Ramas Terrestres | Lowercase "stems"/"branches" only when repeated in one sentence. Things are "named after" a branch, not "named by". |
| 天干地支 (the term) | Stems & Branches | | 今日天干地支 = "Today's Stems & Branches". |
| 宜 / 忌 | Good for / Avoid | Favorable / Evitar | Almanac lists and labels. Not "Do" (reads as a command) or "auspicious". |
| 八卦 / 卦 | Bagua / Gua | Bagua / Gua | |
| 辟卦 | Sovereign Hexagrams | Hexagramas mensuales | |
| 四柱 | Four Pillars | Cuatro Pilares | 年柱/月柱/日柱/時柱 = Year/Month/Day/Hour. |
| 大運 | Luck Pillars | Pilares de la suerte | |
| 日主 | Day Master | Maestro del día | |
| 用神 | Favorable Phase | Útil | Plainer than the literal "Useful God". |
| 十二神 / 建除神 | Day Officer | Dios del día | |
| 農曆 / 公曆 | Lunar / Gregorian | Lunar / Gregoriano | |
| 自訂節日 | Your Days | Tus días | |
| 組件 / 小組件 | widget | widget | zh-Hans: 小组件. |

## Never translate
- 天干地支 as the app name (`CFBundleDisplayName`). As the Knowledge tab title it is translated.
- 十二時辰頌 and other quoted verse.
- The dial and wheel glyphs (子丑寅…, 甲乙丙…, trigram and hexagram symbols, 干支 pairs, 八字 pillars).
- Placeholder-only keys (`%@ · %@`, `%@ %@` …) and ⌘ shortcuts. These are marked Don't Translate.

## English style
- Labels, headers and titles use Title Case ("Missing Phases", "Five Phase Balance").
- Descriptions and running text use sentence case.
- Decided 2026-12-09 from a native English reader's view: the 時辰, 五行, 宜 and 今日天干地支 rows above.

## Locale specifics
- Dates, times, numbers and units go through `formatted()`; don't write them into strings.
- Counts are `Int` (`%lld`) with plural variants in en/es. Chinese countdowns spell numbers out
  (十五日後) through a separate `%@` key used only in Chinese.
- Widget gallery text must be short: small widgets truncate long English and Spanish.
- Spanish solar-term names truncate in `ChineseTranditionalCalendarUI`'s month grid (see roadmap).

## Review
Agent or tool translations are `machine_translated` until a person reviews them. Before a release,
list strings still in that state per language with Xcode's `LocalizationStatus` and report the count.
