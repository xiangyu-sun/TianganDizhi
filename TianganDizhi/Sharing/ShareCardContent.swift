//
//  ShareCardContent.swift
//  TianganDizhi
//
//  What a share card says, as plain strings. Everything is worked out here, in an
//  explicit `DisplayLanguage`, so the views only lay text out and tests can pin each
//  card in Traditional Chinese and English whatever language the host runs in.
//

import Bagua
import ChineseAstrologyCalendar
import Foundation

// MARK: - ShareCard

/// A card the app can turn into a PNG and share.
enum ShareCard: Hashable, Sendable {
  case today(TodayCardContent)
  case specialDay(SpecialDayCardContent)
  case hexagram(HexagramCardContent)
  /// The day's 建除 god with its page of art.
  case twelveGod(TwelveGodCardContent)

  /// The title shown in the share sheet's preview.
  var title: String {
    switch self {
    case .today(let content): content.previewTitle
    case .specialDay(let content): content.name
    case .hexagram(let content): content.name
    case .twelveGod(let content): content.previewTitle
    }
  }

  /// The text that travels with the picture: the app's name and its App Store link,
  /// so a card posted to WeChat, 小紅書 or Instagram points back to the app.
  /// The season the card's background is painted for.
  var season: ShareCardSeason {
    switch self {
    case .today(let content): content.season
    case .specialDay(let content): content.season
    case .hexagram(let content): content.season
    case .twelveGod(let content): content.season
    }
  }

  var message: String {
    "TianganDizhi · 天干地支\n\(ShareCardLinks.appStore.absoluteString)"
  }
}

// MARK: - ShareCardLinks

enum ShareCardLinks {
  /// The App Store page of the app.
  static let appStore = URL(string: "https://apps.apple.com/app/id1530596254")!
}

// MARK: - ShareCardSeason

/// The season a card is painted for: its background tint and motif. Seasons follow
/// the 節氣, so spring starts at 立春 (not the equinox), and the 春節 days get the
/// red-and-gold New Year paper.
enum ShareCardSeason: Hashable, Sendable, CaseIterable {
  case spring
  case summer
  case autumn
  case winter
  /// 春節 and 元宵: the New Year paper.
  case newYear

  /// The season of the 節氣 period `jieqi` belongs to: 立春–驚蟄 is spring, and so on.
  init(jieqi: Jieqi) {
    // 立春 has raw value 21; shifting by 3 puts 立春, 立夏, 立秋, 立冬 at 0, 6, 12, 18.
    switch ((jieqi.rawValue + 3) % 24) / 6 {
    case 0: self = .spring
    case 1: self = .summer
    case 2: self = .autumn
    default: self = .winter
    }
  }

  /// The season of `date` in `timeZone`, with the New Year paper on 春節 and 元宵.
  init(date: Date, timeZone: TimeZone) {
    switch date.chineseFestival(timeZone: timeZone) {
    case .springFestival, .lanternFestival:
      self = .newYear
    default:
      self = date.jieqi(in: timeZone).map(ShareCardSeason.init(jieqi:)) ?? .winter
    }
  }

  /// The season of a lunar month, 1 (正月) to 12: three months to a season.
  init(lunarMonth: Int) {
    self = [.spring, .summer, .autumn, .winter][((lunarMonth - 1) % 12 + 12) % 12 / 3]
  }
}

// MARK: - Text helpers

private extension DisplayLanguage {
  /// `locale` for formatting dates in this language.
  var formattingLocale: Locale { Locale(identifier: identifier) }
}

private func longDate(_ date: Date, language: DisplayLanguage, timeZone: TimeZone = .current) -> String {
  var style = Date.FormatStyle(date: .complete, time: .omitted, locale: language.formattingLocale, timeZone: timeZone)
  style.calendar = Calendar(identifier: .gregorian)
  return date.formatted(style)
}

// MARK: - TodayCardContent

/// The 時辰 tab as a card: the current 時辰 and 刻, the lunar date, today's festival or
/// 節氣, and the day's 宜 and 忌.
struct TodayCardContent: Hashable, Sendable {

  /// 宜 and 忌 for the day: library prose that exists only in Chinese.
  struct Almanac: Hashable, Sendable {
    let doLabel: String
    let doText: String
    let dontLabel: String
    let dontText: String
    /// "Shown in Chinese", outside Chinese, where the two lines above are not translated.
    let chineseOnlyNote: String?
  }

  let language: DisplayLanguage
  /// "今日" / "Today".
  let heading: String
  let gregorianDate: String
  let lunarDate: String
  /// The 建除 god of the day (建, 除 …), shown with the lunar date.
  let twelveGod: String?
  /// The branch's glyph (子 … 亥), kept as a Chinese glyph in every language.
  let shichenGlyph: String
  /// 子時 / "Zǐ hour".
  let shichenName: String
  /// The current 刻: 三刻 / "Quarter 3".
  let ke: String
  /// "23:00–00:59".
  let hourRange: String
  /// The alias and organ line: 夜半 · 膽.
  let alias: String
  let festival: String?
  /// Today's 節氣 or the countdown to the next one.
  let jieqi: String
  /// "星象: 星宿" line.
  let mansion: String
  let almanac: Almanac?
  /// The season the card's background is painted for.
  let season: ShareCardSeason

  var previewTitle: String {
    String(localized: "今日天干地支", bundle: language.localizationBundle, comment: "Title of the share sheet's preview for the shareable card of today's 時辰")
  }

  /// The lunar date uses device time, like the 時辰 screen's title; the 東八區 setting
  /// only governs 節氣 and festivals.
  static func make(date: Date, language: DisplayLanguage) -> TodayCardContent {
    let bundle = language.localizationBundle
    let lunar = date.lunarDateWithZodiac(language: language)

    let glyph: String
    let name: String
    let ke: String
    let range: String
    let alias: String
    if let shichen = date.shichen {
      let dizhi = shichen.dizhi
      glyph = dizhi.chineseCharacter
      name = dizhi.localizedHourName(in: language)
      ke = shichen.keText(language: language)
      let clock = Date.FormatStyle(date: .omitted, time: .omitted, locale: Locale(identifier: "en_GB"), timeZone: shichen.calendar.timeZone)
        .hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
      range = "\(shichen.startDate.formatted(clock))–\(shichen.endDate.formatted(clock))"
      let organ = dizhi.luizhu.organText(in: language)
      alias = language.isChinese
        ? "\(dizhi.aliasName.converted(to: language)) · \(organ)"
        : "\(dizhi.aliasName) · \(organ)"
    } else {
      (glyph, name, ke, range, alias) = ("", "", "", "", "")
    }

    let god = date.twelveGod()
    var almanac: Almanac?
    if let god {
      almanac = Almanac(
        doLabel: String(localized: "宜", bundle: bundle),
        doText: god.do.converted(to: language),
        dontLabel: String(localized: "忌", bundle: bundle),
        dontText: god.dontDo.converted(to: language),
        chineseOnlyNote: language.isChinese ? nil : String(localized: "以下內容僅提供中文", bundle: bundle))
    }

    let mansion = LunarMansion.lunarMansion(date: date)
    return TodayCardContent(
      language: language,
      heading: String(localized: "今日", bundle: bundle),
      gregorianDate: longDate(date, language: language),
      lunarDate: lunar,
      twelveGod: god?.localizedName(in: language),
      shichenGlyph: glyph,
      shichenName: name,
      ke: ke,
      hourRange: range,
      alias: alias,
      festival: date.chineseFestival(timeZone: .solarTerm)?.localizedName(in: language),
      jieqi: date.jieQiDisplayText(language: language),
      mansion: String(
        localized: "星象：\(mansion.fourSymbol.localizedName(in: language))，星宿：\(mansion.shortName(in: language))",
        bundle: bundle),
      almanac: almanac,
      season: ShareCardSeason(date: date, timeZone: .solarTerm))
  }
}

// MARK: - SpecialDayCardContent

/// A festival, 節氣 or 自訂節日 as a card.
struct SpecialDayCardContent: Hashable, Sendable {

  enum Kind: Hashable, Sendable {
    case festival
    case jieqi
    case custom
  }

  let language: DisplayLanguage
  let kind: Kind
  let name: String
  /// The source's category label: 節日, 節氣 …
  let category: String
  let dateText: String
  /// "Today", "In 15 days".
  let daysText: String
  /// A note under the name: a festival's meaning or a 節氣's health tip. May be empty.
  let detail: String
  /// Set when `detail` is Chinese text in a UI that is not, to say so.
  let chineseOnlyNote: String?
  /// For a 節氣 card: its 七十二候 line.
  let pentad: String?
  /// For a 節氣 card: the name of the term's artwork in the asset catalog.
  let artworkName: String?
  /// The season the card's background is painted for.
  let season: ShareCardSeason

  /// A day from ``SpecialDayCatalog``, `daysUntil` days away.
  static func make(day: SpecialDay, daysUntil: Int, language: DisplayLanguage, timeZone: TimeZone = .solarTerm) -> SpecialDayCardContent {
    let kind: Kind = switch day.kind {
    case .festival: .festival
    case .jieqi: .jieqi
    default: .custom
    }
    let term = kind == .jieqi ? day.date.jieqi(in: timeZone) : nil
    return SpecialDayCardContent(
      language: language,
      kind: kind,
      name: day.name,
      category: day.category,
      dateText: longDate(day.date, language: language, timeZone: timeZone),
      daysText: daysUntil.daysUntilText(language: language),
      detail: day.detail,
      chineseOnlyNote: kind == .jieqi && SpecialDayCatalog.solarTermNotesNeedCaption(in: language)
        ? String(localized: "以下內容僅提供中文", bundle: language.localizationBundle) : nil,
      pentad: term?.qishierHou.converted(to: language),
      artworkName: term?.imageName,
      season: ShareCardSeason(date: day.date, timeZone: timeZone))
  }

  /// A solar term, from the 節氣 list. `daysUntil` is 0 for the term that is current.
  static func make(jieqi: Jieqi, startDate: Date, daysUntil: Int, language: DisplayLanguage, timeZone: TimeZone = .solarTerm) -> SpecialDayCardContent {
    let bundle = language.localizationBundle
    // Spanish has translated solar-term notes; other non-Chinese languages get the
    // Chinese health tip with a caption, as the 節氣 list shows it.
    let spanishDetail = language == .es ? LocalizedJieqiContentProvider(language: language).detail(for: jieqi) : nil
    let chineseOnly = !language.isChinese && spanishDetail == nil
    return SpecialDayCardContent(
      language: language,
      kind: .jieqi,
      name: jieqi.localizedName(in: language),
      category: String(localized: "節氣", bundle: bundle),
      dateText: longDate(startDate, language: language, timeZone: timeZone),
      daysText: daysUntil.daysUntilText(language: language),
      detail: language.isChinese ? jieqi.healthTip.converted(to: language) : (spanishDetail ?? jieqi.healthTip),
      chineseOnlyNote: chineseOnly ? String(localized: "以下內容僅提供中文", bundle: bundle) : nil,
      pentad: jieqi.qishierHou.converted(to: language),
      artworkName: jieqi.imageName,
      season: ShareCardSeason(jieqi: jieqi))
  }
}

// MARK: - TwelveGodCardContent

/// The day's 建除 god as a card: its page of art, its name and meaning, and the day's
/// 宜 and 忌.
struct TwelveGodCardContent: Hashable, Sendable {
  let language: DisplayLanguage
  /// "十二建除神" / "12 Day Officers".
  let caption: String
  let gregorianDate: String
  let lunarDate: String
  /// The god's glyph (執), kept as a Chinese glyph in every language.
  let name: String
  /// The English name outside Chinese ("Hold"); empty in Chinese.
  let gloss: String
  /// What the god stands for: library prose that exists only in Chinese.
  let meaning: String
  let almanac: TodayCardContent.Almanac
  /// The name of the god's page in the asset catalog.
  let artworkName: String
  /// The season the card's background is painted for.
  let season: ShareCardSeason

  var previewTitle: String {
    language.isChinese ? name : "\(name) · \(gloss)"
  }

  /// The god ruling `date`, or `nil` when the library has none for it. The lunar date
  /// uses device time, like the 時辰 screen's title.
  static func make(date: Date, language: DisplayLanguage) -> TwelveGodCardContent? {
    guard let god = date.twelveGod() else { return nil }
    return make(god: god, date: date, language: language)
  }

  static func make(god: TwelveGods, date: Date, language: DisplayLanguage) -> TwelveGodCardContent {
    let bundle = language.localizationBundle
    return TwelveGodCardContent(
      language: language,
      caption: String(localized: "十二建除神", bundle: bundle),
      gregorianDate: longDate(date, language: language),
      lunarDate: date.lunarDateWithZodiac(language: language),
      name: god.localizedName(in: language.glyphLanguage),
      gloss: language.isChinese ? "" : god.localizedName(in: language),
      meaning: god.meaning.converted(to: language),
      almanac: TodayCardContent.Almanac(
        doLabel: String(localized: "宜", bundle: bundle),
        doText: god.do.converted(to: language),
        dontLabel: String(localized: "忌", bundle: bundle),
        dontText: god.dontDo.converted(to: language),
        chineseOnlyNote: language.isChinese ? nil : String(localized: "以下內容僅提供中文", bundle: bundle)),
      artworkName: god.pinYinWithoutAccent,
      season: ShareCardSeason(date: date, timeZone: .solarTerm))
  }
}

// MARK: - HexagramCardContent

/// A 辟卦 as a card: the hexagram's six lines, its name and the month it rules.
struct HexagramCardContent: Hashable, Sendable {

  /// Which month cycle the card's hexagram comes from.
  enum Reckoning: Hashable, Sendable {
    /// 陰曆十二辟卦: the lunar month.
    case lunar
    /// 陽曆十二辟卦: the Gregorian month.
    case solar
  }

  let language: DisplayLanguage
  /// The hexagram's glyph name (泰), kept as a Chinese glyph in every language.
  let name: String
  /// English gloss ("Peace") and pinyin; empty in Chinese.
  let gloss: String
  /// Six lines from the bottom up; `true` is a solid (yang) line.
  let lines: [Bool]
  /// The hexagram's Unicode symbol, drawn when its lines are not known.
  let symbol: String
  /// The hexagram's place in the King Wen sequence, 1 to 64.
  let number: Int
  let numberText: String
  /// The month the hexagram rules: 正月 / "1st Month", or January.
  let monthText: String
  /// "陰曆十二辟卦" / "Sovereign Hexagrams by Lunar Month".
  let caption: String
  /// The season the card's background is painted for: the season of the hexagram's
  /// month (泰, 大壯, 夬 rule spring).
  let season: ShareCardSeason

  /// The 辟卦 for `date`.
  ///
  /// The twelve start at 泰 (正月, February) and follow the months round, so a month
  /// number maps to `month - 1` for lunar months and `month - 2` (wrapping) for Gregorian ones.
  static func make(date: Date, reckoning: Reckoning, language: DisplayLanguage) -> HexagramCardContent? {
    let bundle = language.localizationBundle
    let index: Int
    let monthText: String
    let caption: String
    switch reckoning {
    case .lunar:
      // Device-time lunar month, like the rest of the app's lunar dates. A leap month
      // takes the 辟卦 of the month it repeats (閏六月 → 遯).
      guard let month = date.lunarDate(.chineseCalendar)?.month else { return nil }
      index = month.number - 1
      monthText = month.localizedName(in: language)
      caption = String(localized: "陰曆十二辟卦", bundle: bundle)
    case .solar:
      let month = Calendar(identifier: .gregorian).component(.month, from: date)
      index = (month - 2 + 12) % 12
      monthText = RecurringDay.monthText(month, reckoning: .gregorian, language: language)
      caption = String(localized: "陽曆十二辟卦", bundle: bundle)
    }
    guard ShierPiguas.indices.contains(index) else { return nil }
    return make(hexagram: ShierPiguas[index], monthText: monthText, caption: caption, language: language)
  }

  static func make(hexagram: Hexagram, monthText: String, caption: String, language: DisplayLanguage) -> HexagramCardContent {
    let symbol = hexagram.hexagramSymbol
    let number = symbol?.number ?? 0
    let gloss: String
    if language.isChinese || symbol == nil {
      gloss = ""
    } else {
      gloss = DisplayLanguage.gloss(symbol?.pinyin ?? "", hexagram.localizedName(in: language))
    }
    return HexagramCardContent(
      language: language,
      name: hexagram.localizedName(in: language.glyphLanguage),
      gloss: gloss,
      lines: Self.lines(of: hexagram),
      symbol: hexagram.symbol,
      number: number,
      numberText: String(localized: "第\(number)卦", bundle: language.localizationBundle, comment: "A hexagram's place in the King Wen sequence; %lld is 1 to 64"),
      monthText: monthText,
      caption: caption,
      season: season(of: hexagram))
  }

  /// The twelve 辟卦 start at 泰 for 正月; any other hexagram gets winter's quiet paper.
  private static func season(of hexagram: Hexagram) -> ShareCardSeason {
    guard let index = ShierPiguas.firstIndex(where: { $0.chineseCharacter == hexagram.chineseCharacter }) else {
      return .winter
    }
    return ShareCardSeason(lunarMonth: index + 1)
  }

  /// The six lines of one of the twelve 辟卦, bottom to top: they are the sun's
  /// year, one yang line added each month from 復 to 乾 and one taken away from 姤 to 坤.
  static func lines(of hexagram: Hexagram) -> [Bool] {
    let yang: [String: Int] = ["復": 1, "臨": 2, "泰": 3, "大壯": 4, "夬": 5, "乾": 6]
    let yin: [String: Int] = ["姤": 1, "遯": 2, "否": 3, "觀": 4, "剝": 5, "坤": 6]
    if let count = yang[hexagram.chineseCharacter] {
      return (0..<6).map { $0 < count }
    }
    if let count = yin[hexagram.chineseCharacter] {
      // 姤 has one yin line at the bottom, 坤 six: the yin lines fill from the bottom up.
      return (0..<6).map { $0 >= count }
    }
    return []
  }
}
