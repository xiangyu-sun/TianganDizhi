# Marketing gaps and fan-out plan

Research from 2026-12-07 (app 2.84.0). Goal: find what the app lacks for growth/marketing and
split the work into parallel streams for Sonnet (high effort) agents.

## What already exists (don't redo)
- App Store metadata in 13 locales; zh keywords dense; en/fr keywords near the 100-char limit.
- Fall 2026 creative assets (21:9 header, 3:2 search image) for all 13 locales (`fastlane/creative_assets`).
- Captioned screenshot pipeline `fastlane/marketing_screenshots.py` (only es-ES / es-MX composed).
- Support site with Open Graph tags and a Smart App Banner (`apple-itunes-app`).
- A plain-text `ShareLink` of today's 時辰 buried in `SettingsView`.
- `OnboardingView` exists but only asks about the UTC+8 setting.

## Gaps, ranked by expected impact

| # | Gap | Why it matters |
|---|---|---|
| G1 | **Weak review prompt**: only the third-party `AppStoreReviewPrompt` package (`promoteOnTime: 2`, ungated by version), no write-review link in Settings | Ratings drive conversion and search rank. (Initial research missed the package; stream A replaced it with native `requestReview`.) |
| G2 | **Screenshots stale / missing**: zh-Hant/zh-Hans are raw 5.5"/6.5" captures (some 2020-era), en-US and 9 other locales have no composed set, Mac only zh-Hant | Screenshots are the #1 product-page conversion lever; the core markets (zh, en) are the weakest. |
| G3 | **No shareable image cards** (no `ImageRenderer`) for today's 時辰 / 節氣 / 宜忌 / Bazi / hexagram | Visual cards are how this category spreads (WeChat, 小紅書, Instagram); text share is invisible in Settings. |
| G4 | **Lunar New Year 2027 (Feb 6) not planned**: no In-App Event, no seasonal promo text, no festival push in-app | Biggest seasonal search spike for the category; In-App Events need ASC review ~2–4 weeks ahead. |
| G5 | **No App Shortcuts / Spotlight** (backlog items 1–2) | Siri, Spotlight and Action button are free discovery surfaces; also an App Store "Shortcuts" talking point. |
| G6 | **No What's New / feature tour**; onboarding doesn't show widgets, the hero feature | Users who never add a widget churn; widgets are what the listing sells. |
| G7 | **No "share the app" / referral link** (no apps.apple.com link in-app) | Cheapest word-of-mouth channel. |
| G8 | **ASO**: en-US name is the bare "TianganDizhi" (30 chars available, keyword-weighted); no Custom Product Pages per audience (TCM/經絡, I Ching, widgets, Bazi) | Name carries the most keyword weight; CPPs let Apple Ads / links land on the matching pitch. |
| G9 | **Dead Live Activity** (`ShichenActivityAttributes`, never requested) | Countdown to 節氣/春節 on the Lock Screen is a strong screenshot and seasonal feature. |
| G10 | **No press kit** | Needed for any blog/press outreach around Lunar New Year. |

Not gaps: analytics (deliberately removed; keep it that way — measure with App Store Connect
App Analytics only), website basics.

## Fan-out

All agents: `model: sonnet`, `effort: high`, `isolation: worktree` for code streams, each told to
follow `CLAUDE.md` (strings via `Localizable.xcstrings` with zh-Hant values, `useGTM8` helpers,
no SDKs, two-param `onChange`). File ownership below is exclusive so streams never touch the same
files; `Localizable.xcstrings` is the one shared file — each code stream adds its keys and the
merge step resolves the catalog.

### Wave 1 — parallel, independent (start now)

| Stream | Gap | Owns | Done when |
|---|---|---|---|
| **A. Review prompt** | G1 | new `TianganDizhi/Utilities/ReviewPrompter.swift`, call site in `ContentView.swift`, "Rate on App Store" row in `SettingsView.swift` | `@Environment(\.requestReview)` fires after N meaningful sessions (e.g. 5 launches + 3 days, not on first launch, max once per version, key in `Constants`); settings row opens `apps.apple.com/app/id1530596254?action=write-review`; unit test for the gating logic. |
| **B. Share cards** | G3, G7 | new `TianganDizhi/Sharing/` (card views + `ImageRenderer` helper), share buttons in `MainView`, festival detail, Bazi, Gua detail; move/upgrade the Settings `ShareLink`; "Share the app" row | `ShareLink` with a rendered PNG + `apps.apple.com` link; cards use bundled fonts (not Weibei — licensing), respect `displayLanguage`; snapshot or unit test that each card renders non-empty. |
| **C. ASO metadata** | G8, G4 (text) | `fastlane/metadata/*/name.txt, subtitle.txt, keywords.txt, promotional_text.txt` + `fastlane/fastlane/metadata_mac` mirror | Proposed per-locale name/subtitle/keyword sets (no duplicate words across name+subtitle+keywords, ≤30/30/100), Lunar-New-Year promo text ready to swap in mid-January; a diff table for review. **No upload** — user approves first. Use the `app-store:app-store` skill. |
| **D. LNY In-App Event + CPP brief** | G4, G8 | new `docs/in-app-events.md`, `fastlane/creative_assets/events/` | Event copy (name ≤30, short ≤50, long ≤120) in zh-Hant/zh-Hans/en/ja/ko/vi, 1920×1080 + 1080×1920 event cards from real UI, 3 Custom Product Page briefs with screenshot picks; submission deadline computed (event goes live ~Jan 23, 2027). Manual ASC entry by the user. |
| **E. Press kit** | G10 | new `docs/presskit/` (or support-site repo, if user prefers) | Use `app-ops-kit:presskit`: fact sheet, feature list, 3 descriptions (short/medium/long), icon, screenshot links, contact = support URL (no personal email). |

### Wave 2 — after Wave 1 code merges

| Stream | Gap | Depends on | Owns |
|---|---|---|---|
| **F. Screenshots (zh-Hant, zh-Hans, en-US, then rest)** | G2 | B (share cards and Live Activity are shot-worthy), C (captions should echo keywords) | `fastlane/captures/`, `fastlane/screenshots_marketing/<locale>/`; extend `marketing_screenshots.py` for 6.9" iPhone / 13" iPad / Mac. Follow the `screenshot-pipeline` memory; upload only with approval, verify with `verify_screenshots.rb`. |
| **G. What's New + widget tour** | G6 | A (shares `ContentView` launch flow) | extend `OnboardingView.swift`, new `WhatsNewView.swift`; per-version gate key in `Constants`; tour step deep-links to the widget gallery instructions. |
| **H. Live Activity: countdown to next 節氣 / festival** | G9 | none technically; wave 2 to keep review load low | `ShiChen/Shared/LiveActivity/`, start button on festival detail; uses `currentOrNextSpecialDay` + `TimeZone.solarTerm`. |

### Wave 3 — larger, already scoped in `docs/enhancement-backlog.md`
- **I. App Shortcuts + `AppEntity` for special days** (G5, backlog 1–2). Run the App Intents
  review first (`app-intents-specialist` skill). One agent; touches widget intents, so it runs alone.

### Verification after each wave (main session, not fanned out)
1. Merge worktree branches into `master` one by one; resolve `Localizable.xcstrings`.
2. `build-fixer` agent: iOS, macOS, watchOS builds.
3. `test-runner` agent: `TianganDizhiTests` (incl. `LocalizationCatalogTests`).
4. `calendar-reviewer` agent on B, G, H (dates, time zones, strings).
5. CHANGELOG entry; user decides on release and any App Store Connect upload.

## Timing
Lunar New Year is 2027-02-06. For the In-App Event and seasonal screenshots to matter, Wave 1
should merge by ~Dec 20 and the build with A/B/G ship by mid-January.
