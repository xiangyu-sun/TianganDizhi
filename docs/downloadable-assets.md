# Downloadable assets: shrinking the illustration payload

Research and design only (2026-12-17). Nothing here is implemented; no project file, asset
catalog or Swift file was touched. Read after `docs/fonts.md` (same "what ships where" logic).

## Decision (2026-12-17)
Owner chose **phase 1 only**. Phase 2 (self-hosted download) is deferred; revisit only if the
app size target drops well below ~25 MB or much more art is planned.

**Phase 1 implemented (uncommitted, 2026-12-17):**
- 建除: the 12 PNGs are now `<name>.jpg` (q85, 1024×1536, no alpha) in `Jianchu.xcassets`
  (41 MB → 10 MB on disk); each imageset's `Contents.json` points at the `.jpg`.
- Watch: the `ShichenWatch Watch App` Resources phase now uses `ShiChen/JieqiWidget.xcassets`
  (400 px) instead of `Jieqi.xcassets` (`project.pbxproj`, build file `99A0B7AB…`).
- `fastlane/regen_images.py install` writes 建除 as JPEG q85 (and defaults to `.jpg`).
- `BundledArtworkTests` (in `TianganDizhiTests.swift`) checks that all 12 + 24 names resolve
  in the app bundle.
- Measured after the change (Debug sim builds, compiled `Assets.car`): iOS app **43.2 → 24.5 MB**
  (−18.6 MB); watch app **3.9 MB** (it carried the 8.0 MB `Jieqi.xcassets`, now the 1.0 MB widget
  set, so ≈ −7 MB). Watch, macOS and iOS builds succeed; `BundledArtworkTests` passes (36 names).
  The other 4 failures in `TianganDizhiTests` are unrelated 1-day plural strings
  (`SpanishLocalizationTests`, `EnglishLocalizationTests`: "Tomorrow"/"Mañana" expected, "in 1
  days" returned); I touched neither the strings nor those tests.
- Still to eyeball on device: the 建除 pages (banding) and the watch 節氣 list sharpness.
- Not done: JPEG recompression of the iOS/macOS 節氣 set (optional step 3 below).

## TL;DR
- **Do phase 1 now, and probably stop there.** Re-encode the 12 建除 PNGs to JPEG inside the
  existing catalog: compiled `Assets.car` goes **29.3 MB → ~9.4 MB (−20 MB)** with no new
  infrastructure, no network, no review risk. Separately, point the watch app at the small
  widget copies of the 節氣 art (**−~6.5 MB on the watch**, free).
- A download system would only save the *remaining* ~9 MB (minus a bundled placeholder) while
  adding a server, a China-reachability risk, a privacy-label question and a first-run empty
  state. Not worth it unless the owner wants the app well under ~20 MB.
- **On-Demand Resources is out** (deprecated, and App Store Connect stops accepting ODR from
  apps that never used it in early 2027). **Apple-hosted Background Assets is out for now**
  (needs iOS/macOS 26, our minimums are 17/14; no watchOS; China behaviour undocumented).
- Surprise finding: **the widgets do not use `Jieqi.xcassets` at all** (they have their own
  400 px copies), so "widgets must work offline" does not constrain the 節氣 set.
- Surprise finding 2: **HEIC inside an asset catalog makes the app bigger** (24.7 MB compiled),
  because `actool` stores it lossless. Only loose HEIC files (outside the catalog) are small.

## 1. Where each set is used today

### 建除 — `TianganDizhi/Tabs/Knowledge/Jianchu.xcassets` (41 MB on disk, 29.3 MB compiled)
12 imagesets (`bi`, `cheng`, … `zhi`), each a single universal 1024×1536 RGB PNG without alpha,
so JPEG is lossless in terms of features. Catalog is a member of **`TianganDizhi` only**
(`project.pbxproj`: `99B59A442E0AFC8B0068FDED` in the `46AB55C5…` Resources phase). Not in any
widget or watch Resources phase.

Single consumer: `TwelveGodsListView.swift` (`Knowledge` → 十二建除神, reached from
`KnowledgeView.swift:42` and from `AppRouter.swift:43-45` for the LuckWidget deep link):

```swift
// TwelveGodsListView.swift:26-37 (iOS) and 43-55 (macOS)
Image(god.pinYinWithoutAccent).resizable().scaledToFit().ignoresSafeArea()...
    .overlay(TwelveGodCell(god: god, isToday: god == todayGod))
```

- iOS: paged `TabView` of full-screen art with 宜/忌 text overlaid. macOS: same `TabView`.
- watchOS: `TwelveGodsListView.swift` is compiled into the watch target too, but its
  `#if os(watchOS)` branch is a text-only `List`; the art is never used there.
- The **text overlay (`TwelveGodCell`) does not depend on the image**, so a missing image
  degrades the page's look, not its content.
- Missing image today: `Image("name")` with an unknown name renders nothing (and logs a
  warning); there is no placeholder. In practice it cannot happen because the catalog is
  bundled. `TianganDizhiTests` has no test that pins the 12 names.

### 節氣 — `TianganDizhi/AppWidgetShared/Jieqi.xcassets` (7.7 MB, 24 × 1024² JPEG, ~8.0 MB compiled)
Name mapping: `Jieqi.imageName` (`AppWidgetShared/Jieqi+Image.swift:23`); accessors
`Jieqi.image` (`UIImage(named:) ?? UIImage()` on iOS/watchOS; `NSImage(imageLiteralResourceName:)`
on macOS). Missing image today: iOS/watchOS give an empty `UIImage()` (blank), macOS gives an
image with no representation (blank, logged); nothing crashes.

| Consumer | Target(s) | Source of the pixels | Display size |
|---|---|---|---|
| `JieqiCell` (節氣 list), `JieqiCell.swift:34,54,59` | app, macOS, **watch app** | `Jieqi.xcassets` | list thumbnail, ≤ ~300 pt |
| Share card, `ShareCardViews.swift:749` via `ShareCardContent.swift:262,283` (`artworkName`) | app (iOS/macOS) | `Jieqi.xcassets` by name | 448×236 pt rendered at 2x (≈ 896×472 px, `scaledToFill`), so **needs ~900 px+** |
| `JieqiWidget.swift:83,85`, `JieqiHealthMediumView.swift:56,60`, `SpecialDayMediumView.swift:144,148` | iOS widgets, Mac widget, watch widgets | **`ShiChen/JieqiWidget.xcassets`** (24 × 400² JPEG, 1.1 MB), same names | widget sizes |

Verified in `project.pbxproj`: `Jieqi.xcassets` is in the Resources phases of `TianganDizhi`
(`99A0B79C…`) and `ShichenWatch Watch App` (`99A0B79B…`) only. The widget extensions
(`ShiChenExtension`, Mac, watch complications) list `JieqiWidget.xcassets`
(`99A0B7A7/A9/AA…`) instead; `Jieqi+Image.swift` is compiled into all of them but resolves
against each bundle's own catalog. So the premise "Jieqi.xcassets is compiled into at least one
widget extension" is not the case today: widgets are already independent and offline.

The watch app therefore ships 24 × 1024² images (8 MB) that it shows at ~200 pt wide
(≤ ~410 px on the largest watch). That is the cheapest saving in this document.

### Everything else that is big (for context)
- Compiled iOS app `Assets.car` in the current Debug build: 43 MB (Jianchu 29 + Jieqi 8 + rest).
- `WidgetFonts/LXGWWenKaiTC-Medium.ttf`: 15 MB, in the widget extension. Out of scope here but
  larger than the whole 節氣 set; a subset font would be the next size lever (see `docs/fonts.md`).
- `.git` is 805 MB, irrelevant to app size.

## 2. Options on iOS 17 / macOS 14 / watchOS 10

Measured with `xcrun actool --platform iphoneos --minimum-deployment-target 17.0`
(iPhone + iPad) on copies of the catalogs in a scratch directory; sizes are the compiled
`Assets.car`, which is what the App Store thins and ships. 建除 baseline: **29.3 MB**.

| Option | 建除 shipped size | Saves | Works on min OS | Offline | Infra / risk |
|---|---|---|---|---|---|
| (0) Today, PNG in catalog | 29.3 MB | — | yes | yes | — |
| (a1) Catalog `"compression-type": "lossy"` | 19.1 MB | −10 MB | yes (actool setting) | yes | one-line per imageset; quality needs eye check |
| **(a2) JPEG q80–85 in catalog** | **9.4–9.8 MB** | **−19.5 to −20 MB** | yes | yes | none; looked identical at 1:1 on a detail crop (woodcut texture hides artefacts) |
| (a3) HEIC in catalog | 24.7 MB | −4.6 MB | yes | yes | **actool stores HEIC lossless; do not do this** |
| (a4) Loose HEIC files (outside catalog) | 5.2–5.6 MB | −24 MB | yes (ImageIO) | yes | custom loader, no catalog features; only ~4 MB better than (a2) |
| (b) On-Demand Resources | ~0 | −29 MB | iOS only; **no macOS, no watchOS** | after first fetch | **deprecated, see below** |
| (c) Apple-hosted Background Assets | ~0 | −29 MB | **iOS/iPadOS/macOS 26+ only** | after first fetch | extension target, separate App Review, China unknown |
| (c′) Background Assets, unmanaged self-hosted | ~0 | −29 MB | iOS 16.1+/macOS 13+ (third-party source) | after first fetch | extension target + own hosting + manifest |
| **(d) Plain `URLSession` + local cache** | placeholder only (0.5–2 MB) | −27 to −28 MB (or −8 MB after phase 1) | yes | after first fetch | own hosting, China reachability, UX |
| (e) Keep 節氣 bundled, download only 建除 | as (d) | as (d) | yes | 節氣 always | this is simply what (d) already assumes |

### (b) On-Demand Resources — reject
- Apple's [ODR size-limit page](https://developer.apple.com/help/app-store-connect/reference/app-uploads/on-demand-resources-size-limits/):
  "deprecated on Apple platforms as of iOS 27, iPadOS 27, tvOS 27, and visionOS 27, and support
  will be removed in future releases"; "Starting in early 2027, App Store Connect will no longer
  accept uploads containing On-Demand Resources from new apps or apps that have never used this
  feature" (we never have); "macOS and watchOS don't support On-Demand Resources".
- So it would not cover our Mac build, and the door closes within weeks.

### (c) Apple-hosted Background Assets — not viable on our minimums
- [App Store Connect help](https://developer.apple.com/help/app-store-connect/manage-asset-packs/overview-of-apple-hosted-asset-packs):
  Managed Background Assets (the system-managed, Apple-hosted path) targets **iOS/iPadOS/macOS/
  tvOS/visionOS 26+**; localized packs need 27+. watchOS is not mentioned. WWDC25 session
  [325](https://developer.apple.com/videos/play/wwdc2025/325/) covers integration: a *Background
  Download* extension target, `BAAppGroupID`/`BAHasManagedAssetPacks`/`BAUsesAppleHosting`
  in Info.plist, same app group, `ba-package`/Transporter upload, `ba-serve` for local testing
  (HTTPS + custom CA on each test device).
- Third-party analyses ([1](https://blakecrosley.com/blog/on-demand-resources-deprecated-background-assets),
  [2](https://schmittsfn.com/blog/2026/background-assets-in-production)) add: asset packs go
  through their own App Review track, a reviewer hitting a "download to use" gate is a
  Guideline 2.1 risk, and the OS does not purge packs, the app must `remove` them. They also state the
  unmanaged self-hosted path works from iOS 16.1 / macOS 13 and still needs a downloader
  extension. I could not confirm the exact availability table on Apple's own symbol pages
  (the fetched pages were empty), so treat the 16.1/13 figure as unverified.
- Using it would mean two code paths (Apple-hosted on 26+, something else on 17–25), the
  extension target in every platform, and nothing for watchOS.
- **Mainland China: not documented anywhere I could find.** Apple states hosting is included
  in the Developer Program but says nothing about delivery inside China. Do not rely on it
  without asking Apple Developer Support.

### (d) Self-hosted `URLSession` — the only download option that fits
Works on every minimum OS, needs no extension target, no entitlement (`ENABLE_APP_SANDBOX`
already has `ENABLE_OUTGOING_NETWORK_CONNECTIONS = YES`), and is not a third-party SDK. The
hard part is hosting, see below.

## 3. Hard constraints

- **No analytics / third-party SDKs (CLAUDE.md, `docs/dependencies.md`).** (d) uses only
  `URLSession`, `CryptoKit`, `FileManager`. No Firebase/Google. Hosting must not add trackers or
  tracking cookies; request logs must not be linked to users.
- **Privacy manifest / App Privacy label.** The app currently makes no network calls of its own
  to our infrastructure (only WeatherKit; `grep` finds no `URLSession` in `TianganDizhi/` or
  `ShiChen/`), and `PrivacyInfo.xcprivacy` declares no collected data. A download adds an HTTPS
  request that exposes the device IP (and user agent) to our host. Whether this changes the
  "Data Not Collected" label depends on whether the host logs/retains it. **Open question for
  the owner**; a host with logging off (or a CDN with IP-anonymised logs) is safest.
- **Mainland China.** Foreign static hosts (GitHub Pages/Releases, Cloudflare, S3, Firebase
  Hosting) are intermittently slow or blocked there, so a download-only design can leave
  mainland users with permanent placeholders. Mitigations: (1) bundle a placeholder and never
  gate content on the image; (2) host on a mainland-reachable CDN (Alibaba OSS / Tencent COS /
  Qiniu). From general knowledge, a *custom domain* served from mainland China needs ICP filing
  and default bucket domains do not, but **I did not verify this**; (3) try two base URLs
  (mainland first, global second). None of this is testable from here; treat reachability as an
  open question until someone downloads from a mainland network.
- **Offline-first.** Bundled art is the only way to guarantee a first-launch-offline experience.
  With (d), the first visit to 十二建除神 offline shows placeholders; everything else (all text,
  today's 宜忌) works.
- **App Review.**
  - Guideline 2.5.2 forbids downloading/executing *code* that changes functionality; images
    are data. Fine.
  - Guideline 4.2.3(ii): additional resources needed "on initial launch" need a size
    disclosure and prompt. Ours are not needed to function and are not fetched on launch, only
    when the user opens the page, and a bundled placeholder is present. Not triggered.
  - Mac App Store 2.4.5(iv): apps "may not download or install … additional code, or
    resources to add functionality or significantly change the app from what we see during
    the review process". Decorative art does not add functionality, but the reviewer must
    still see the real art: keep the files hosted for the review period and mention it in the
    review notes.
  - (Quotes from [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).)

## 4. Product principle: nobody is blocked by the update

Both sets live in the Knowledge tab, not on the first screen (時辰 clock). So whatever we
choose must satisfy these rules, which also decide between the options:

1. **Opening or updating the app never waits on art.** No download at launch, no progress gate,
   no "download required" prompt, nothing that changes the first screen or the update size
   the user sees in the App Store.
2. **Every page works without its picture.** 建除 text (含宜/忌), the 節氣 list and share cards
   keep working with the art absent; the art is an enhancement.
3. **Today's page should usually already be ready.** Prefetch quietly (see phase 2) so the user
   rarely meets a placeholder at all; if they do, it is a calm placeholder, not an error.
4. **Existing users lose nothing.** After the update the new bundle simply has smaller images;
   with phase 2, users who open 十二建除神 offline right after updating see placeholders until
   they next have a connection.

Consequence: phase 1 satisfies all four by construction (art stays in the bundle). Phase 2 can
satisfy them with a bundled placeholder + background prefetch, but rule 4 is its one real
weak spot (first visit offline) and cannot be fully removed.

## 5. Pros and cons

| | Pros | Cons |
|---|---|---|
| **Phase 1: JPEG in the bundle (+ slim watch set)** | −20 MB iPhone/iPad/Mac, −6 MB watch. No server, no network, no privacy-label change. Works offline on first launch and in mainland China. Art is always exactly what App Review saw. Nothing new to break or maintain. Can ship in the next version. | Still ~9.4 MB of 建除 art in every install (≈8 MB more than a download design could save). Lossy JPEG: slight quality loss vs PNG (not visible at 1:1 on the crop I checked, but banding on gradients must be eyeballed on device). Future bigger/more art grows the app again. |
| **Phase 2: self-hosted download of 建除** | Smallest install (−28.5 MB, only ~0.5 MB placeholders). Art can be higher quality or replaced without growing the app. Leaves room for more illustrations later. | Needs a host we maintain; China reachability unverified and may need a mainland CDN (ICP implications). First request exposes IP to our host, which may affect the "Data Not Collected" label. New states to design, localize and test (downloading/failed/offline). First offline visit after update shows placeholders. Marketing screenshots and App Review must see real art (hosting must stay up). More code and more things that can break after we ship; the app currently has zero own-server dependencies. |
| **ODR** | Apple-hosted, no server. | Deprecated; uploads from apps that never used it are rejected from early 2027; no macOS or watchOS. |
| **Apple-hosted Background Assets** | No server; system-managed downloads; 200 GB included. | Needs iOS/macOS 26+ (we support 17/14), so most of our users could not use it or we would need two systems; extension target; separate App Review track; no watchOS; China behaviour undocumented. |
| **Loose HEIC in bundle** | Another ~4 MB smaller than JPEG with no network. | Custom loading code outside the asset catalog; marginal gain. |
| **Catalog `lossy` compression** | One-line change. | Only −10 MB, much worse than JPEG (−20 MB). |

**Recommendation in one line:** ship phase 1; revisit phase 2 only if the owner wants the
app well below ~25 MB or plans much more art, and only after a mainland-reachable host and
the privacy-label question are settled.

## 6. Recommended phased plan

### Phase 1 (do now, ~half a day, zero infrastructure)
1. **建除: JPEG in the existing catalog.** Re-encode the 12 PNGs to JPEG q80–85 (no alpha, so
   no information class is lost), replace `bi.png` etc. with `bi.jpg` and update each
   imageset's `Contents.json` filename. Compiled catalog 29.3 → ~9.4 MB. Check on a 3x iPhone,
   an iPad and macOS before shipping (a detail crop was indistinguishable at 1:1; banding in the
   sky/paper gradients is the thing to look for). Do **not** use HEIC in the catalog.
   `fastlane/regen_images.py install` currently writes PNGs, so it needs a JPEG option, or the
   regen flow will reintroduce them.
2. **Watch: stop bundling the 1024² 節氣 set.** Give the watch target the 400 px
   `ShiChen/JieqiWidget.xcassets` (1.1 MB, same names, already used by the watch widgets)
   instead of `Jieqi.xcassets` (8 MB), or generate a ~512 px set (≈2.5 MB). Saves ~5.5–6.5 MB
   on the watch download. Pure `project.pbxproj` membership change (remove `99A0B79B…` from
   the watch Resources phase, add `99A0B7A…`), no Swift change, because `Jieqi.image` looks
   up by name in the bundle. Needs a look at the watch list at full width for sharpness.
3. Optional: JPEG-recompress the iOS/macOS 節氣 set from 1024² to ~900 px q75 (the share card
   needs ≈896 px; list needs less). Would save ~2–3 MB; skip unless chasing the last MB.
4. Add a small test that all 12 `TwelveGods.pinYinWithoutAccent` names and 24 `Jieqi.imageName`
   values resolve in the main bundle, so a future regen cannot silently drop one.

Expected iPhone/iPad/Mac effect: **≈ −20 MB**; watch: **≈ −6 MB**.

### Phase 2 (only if ~9 MB still matters): self-hosted download of 建除
After phase 1 the download saves only ~8 MB (9.4 MB art − ~1 MB placeholders). If the owner
wants it anyway, or wants to use higher-quality/more art later without growing the app,
implement (d) as below. Decide after seeing the 2.87+ install-size numbers in App Store Connect.

#### Design
- **Placeholder (bundled):** 12 × 384×576 JPEG q70 ≈ **0.5 MB** (or 768×1152 q75 ≈ 2 MB if
  the placeholder should still look decent), in a small `JianchuPlaceholder.xcassets` in
  the app target. Shown with `.blur`/dimmed tint until the real file is present.
- **Content-addressed files:** host `jianchu/<name>.<sha256-8>.jpg` (full art from phase 1,
  or loose HEIC for ~5 MB). Immutable, long cache lifetime. Old app versions keep working
  after art changes, because old URLs stay valid.
- **Integrity:** a `JianchuArtworkManifest.swift` compiled into the app lists
  `name → file, bytes, sha256`. Because the hashes ship in the binary, a hijacked or
  compromised host cannot substitute anything (and App Review sees what we ship). Verify with
  `CryptoKit.SHA256` before atomically moving the file into the cache; on mismatch delete and
  fall back to the placeholder. Only decode with `UIImage`/`NSImage` (ImageIO), never
  anything executable.
- **Cache location:** `Application Support/DownloadedArtwork/jianchu/`, flagged
  `isExcludedFromBackup`. Not `Caches` (the OS may purge it while the user is offline), not
  the app group (only the app target reads it; widgets and watch do not).
- **Store:** `JianchuArtworkStore: ObservableObject` (per CLAUDE.md, no `@Observable`) with
  `@Published` per-god state `{ placeholder, downloading, ready(image), failed }`, injected
  via `.environmentObject` in `TwelveGodsListView`. One in-flight task per file, today's god
  first, then the rest. `URLSessionConfiguration.default` with `waitsForConnectivity = true`
  and a 30 s resource timeout; respect Low Data Mode (`allowsConstrainedNetworkAccess =
  false`) and show a manual "下載插圖" button instead of auto-retrying in that case.
- **Prefetch (so users are not blocked, section 4):** nothing runs at launch or on the 時辰
  screen. Start a low-priority prefetch when the user first opens the Knowledge tab (or a few
  seconds after the app is active on Wi-Fi), today's god first. By the time they tap 十二建除神
  the art is usually already there. Opening that page itself also kicks off any missing file.
  No alert, badge or spinner outside the art area.
- **Failure handling:** never block the page. Failed state shows the placeholder plus a small
  "重試" control; retry on each appear with exponential backoff capped per session; surface
  nothing else. Stale/partial files are deleted. Two base URLs (mainland first) if that
  hosting is set up.
- **Strings:** new keys (e.g. 插圖下載中, 重試, 離線時顯示簡易插圖) need the 5-target
  `AppWidgetShared/Localizable.xcstrings` with explicit zh-Hant values (`LocalizationCatalogTests`)
  and en/zh-Hans/es translations.
- **Tooling:** a script next to `fastlane/regen_images.py` that encodes, hashes, writes the
  manifest Swift file and uploads the files (`regen_images.py publish`).
- **Screenshots:** the fastlane screenshot run must see real art, so prefetch (or seed the
  cache) in the screenshot launch arguments.

#### Files to touch (phase 2)
| File | Change |
|---|---|
| `TianganDizhi/Tabs/Knowledge/TwelveGodsListView.swift` | replace `Image(god.pinYinWithoutAccent)` (iOS `:26-37`, macOS `:43-55`) with `JianchuArtworkView(god:)`; inject the store; watch branch unchanged |
| `TianganDizhi/Tabs/Knowledge/JianchuArtworkView.swift` (new) | placeholder → ready cross-fade, retry control, accessibility hidden as today |
| `TianganDizhi/Utilities/JianchuArtworkStore.swift` (new) | download, verify, cache, published state |
| `TianganDizhi/Utilities/JianchuArtworkManifest.swift` (new, generated) | names, hashes, base URLs |
| `TianganDizhi/Tabs/Knowledge/Jianchu.xcassets` | remove big images (or swap for the thumbnails) |
| `TianganDizhi/AppWidgetShared/Localizable.xcstrings` | new strings |
| `TianganDizhi.xcodeproj/project.pbxproj` | new files **app target only** (the watch target also compiles `TwelveGodsListView.swift` but only its text-only branch, so the new types stay out of it and must not be referenced outside `#if !os(watchOS)`) |
| `TianganDizhiTests/JianchuArtworkStoreTests.swift` (new) | `URLProtocol` stub: success, hash mismatch, offline, cached-hit (Swift Testing) |
| `fastlane/regen_images.py`, `docs/`, `CHANGELOG.md`, App Store review notes | tooling and disclosure |

Share cards and 節氣 do not change.

### Phase 3 (not recommended)
Moving 節氣 out of the bundle. The set is only ~8 MB (≈2 MB after phase 1 tweaks), is used by
share cards that must render offline and instantly, and has per-widget copies already.

## 7. Savings summary (compiled sizes, iPhone/iPad; Mac similar)

| Plan | App Assets.car delta | Watch delta | Extra moving parts |
|---|---|---|---|
| Phase 1 only (a2 + watch slimming) | **≈ −20 MB** (43 → ~23) | **≈ −6 MB** | none |
| Phase 1 + HEIC loose files (a4) | ≈ −24 MB | ≈ −6 MB | custom loader |
| Phase 1 + phase 2 (download 建除, 0.5 MB placeholders) | ≈ −28.5 MB | ≈ −6 MB | server, China, privacy label |
| Phase 2 without phase 1 | ≈ −28 MB | 0 | same as above, more risk |
| ODR / Apple-hosted Background Assets | not available / not viable (§2) | — | — |

## Open questions for the owner
1. Is ~20 MB saved by re-encoding enough, or is there a target app size that forces phase 2?
2. Are you comfortable with JPEG q80–85 for the 建除 art? (If not, q90 is ~13 MB; still −16 MB.)
3. If phase 2: where would it be hosted, and is a mainland-reachable CDN (with its ICP
   implications) available? Is a host with no request logging acceptable for the
   "Data Not Collected" privacy label?
4. Do you want me to ask Apple (Developer Support / forums) whether Apple-hosted assets are
   served inside mainland China, and about the minimum OS for the unmanaged path? Unanswered,
   Background Assets stays off the table.
5. Should `regen_images.py install` write JPEGs for 建除 from now on?
