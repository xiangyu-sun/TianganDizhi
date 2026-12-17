//
//  ShareCardTests.swift
//  TianganDizhiTests
//
//  The shareable cards draw to a PNG of the promised size in Traditional Chinese and
//  English, and say the right things. The test host runs in English, so every card is
//  built with an explicit language. Set SHARE_CARD_SAMPLES_DIR (as
//  TEST_RUNNER_SHARE_CARD_SAMPLES_DIR to xcodebuild) to keep the PNGs for a look.
//

import Bagua
import ChineseAstrologyCalendar
import Foundation
import ImageIO
import Testing
@testable import TianganDizhi

@MainActor
@Suite struct ShareCardTests {

  // MARK: Internal

  // MARK: Rendering

  @Test(arguments: [DisplayLanguage.zhHant, .zhHans, .en])
  func todayCardRendersAPNG(_ language: DisplayLanguage) throws {
    let date = try localNoon(2026, 12, 7)
    try assertRenders(.today(.make(date: date, language: language)), named: "today-\(language.identifier)")
  }

  @Test(arguments: [DisplayLanguage.zhHant, .zhHans, .en])
  func jieqiCardRendersAPNG(_ language: DisplayLanguage) throws {
    // 2026-12-07 is 大雪.
    let date = try chinaNoon(2026, 12, 7)
    let card = try specialDayCard(on: date, language: language, kind: .jieqi)
    try assertRenders(card, named: "jieqi-\(language.identifier)")
  }

  @Test(arguments: [DisplayLanguage.zhHant, .zhHans, .en])
  func festivalCardRendersAPNG(_ language: DisplayLanguage) throws {
    // 2027-02-06 is 春節.
    let date = try chinaNoon(2027, 2, 6)
    let card = try specialDayCard(on: date, language: language, kind: .festival)
    try assertRenders(card, named: "festival-\(language.identifier)")
  }

  @Test(arguments: [DisplayLanguage.zhHant, .zhHans, .en])
  func jieqiListCardRendersAPNG(_ language: DisplayLanguage) throws {
    let date = try localNoon(2026, 12, 7)
    let card = ShareCard.specialDay(.make(jieqi: .majorSnow, startDate: date, daysUntil: 0, language: language))
    try assertRenders(card, named: "jieqi-list-\(language.identifier)")
  }

  @Test(arguments: [DisplayLanguage.zhHant, .zhHans, .en])
  func hexagramCardRendersAPNG(_ language: DisplayLanguage) throws {
    let date = try localNoon(2026, 12, 7)
    for reckoning in [HexagramCardContent.Reckoning.lunar, .solar] {
      let content = try #require(HexagramCardContent.make(date: date, reckoning: reckoning, language: language))
      try assertRenders(.hexagram(content), named: "hexagram-\(reckoning)-\(language.identifier)")
    }
  }

  @Test(arguments: [(2026, 4, 20), (2026, 7, 20), (2026, 10, 10), (2026, 12, 15), (2027, 2, 6)])
  func todayCardRendersInEverySeason(_ day: (Int, Int, Int)) throws {
    let date = try localNoon(day.0, day.1, day.2)
    let card = ShareCard.today(.make(date: date, language: .zhHant))
    try assertRenders(card, named: "season-\(card.season)-\(day.0)-\(day.1)-\(day.2)")
  }

  // MARK: Seasons

  @Test func seasonsStartAtTheFourLi() {
    #expect(ShareCardSeason(jieqi: .startOfSpring) == .spring)
    #expect(ShareCardSeason(jieqi: .awakeningOfInsects) == .spring)
    #expect(ShareCardSeason(jieqi: .grainRain) == .spring)
    #expect(ShareCardSeason(jieqi: .startOfSummer) == .summer)
    #expect(ShareCardSeason(jieqi: .majorHeat) == .summer)
    #expect(ShareCardSeason(jieqi: .startOfAutumn) == .autumn)
    #expect(ShareCardSeason(jieqi: .frostDescent) == .autumn)
    #expect(ShareCardSeason(jieqi: .startOfWinter) == .winter)
    #expect(ShareCardSeason(jieqi: .majorCold) == .winter)
  }

  @Test func springFestivalGetsTheNewYearPaper() throws {
    let date = try chinaNoon(2027, 2, 6)
    #expect(ShareCardSeason(date: date, timeZone: .chinaStandardTime) == .newYear)
    let card = try specialDayCard(on: date, language: .zhHant, kind: .festival)
    #expect(card.season == .newYear)
  }

  @Test func hexagramSeasonFollowsItsMonth() {
    #expect(ShareCardSeason(lunarMonth: 1) == .spring)
    #expect(ShareCardSeason(lunarMonth: 6) == .summer)
    #expect(ShareCardSeason(lunarMonth: 9) == .autumn)
    #expect(ShareCardSeason(lunarMonth: 12) == .winter)
    let tai = HexagramCardContent.make(hexagram: ShierPiguas[0], monthText: "", caption: "", language: .zhHant)
    #expect(tai.season == .spring)
    let kun = HexagramCardContent.make(hexagram: ShierPiguas[9], monthText: "", caption: "", language: .zhHant)
    #expect(kun.season == .winter)
  }

  @Test func renderedImageIs1080By1350() throws {
    let date = try localNoon(2026, 12, 7)
    let image = try #require(ShareCardRenderer.cgImage(for: .today(.make(date: date, language: .zhHant))))
    #expect(image.width == 1080)
    #expect(image.height == 1350)
  }

  @Test func transferableExportsPNG() async throws {
    let date = try localNoon(2026, 12, 7)
    let card = ShareCard.today(.make(date: date, language: .en))
    // `exported(as:)` is new in iOS 18.2 / macOS 15.2; the app itself only needs ShareLink.
    if #available(iOS 18.2, macOS 15.2, *) {
      let data = try await ShareCardImage(card: card).exported(as: .png)
      #expect(data.starts(with: pngSignature))
    }
  }

  // MARK: Today card

  @Test func todayCardInTraditionalChinese() throws {
    // 2026-12-07 12:00 is 午時 (11:00-12:59), 大雪.
    let date = try localNoon(2026, 12, 7)
    let content = TodayCardContent.make(date: date, language: .zhHant)
    #expect(content.heading == "今日")
    #expect(content.shichenGlyph == "午")
    #expect(content.shichenName == "午時")
    #expect(content.lunarDate == date.lunarDateWithZodiac(language: .zhHant))
    #expect(content.lunarDate.contains("年"))
    #expect(content.jieqi == date.jieQiDisplayText(language: .zhHant))
    #expect(content.almanac?.doLabel == "宜")
    #expect(content.almanac?.dontLabel == "忌")
    #expect(content.almanac?.chineseOnlyNote == nil)
  }

  @Test func todayCardInEnglishKeepsGlyphsAndNotesChineseOnlyText() throws {
    let date = try localNoon(2026, 12, 7)
    let content = TodayCardContent.make(date: date, language: .en)
    #expect(content.shichenGlyph == "午")
    #expect(content.shichenName == "Wǔ hour")
    #expect(content.lunarDate == date.lunarDateWithZodiac(language: .en))
    #expect(!content.lunarDate.contains("年"))
    #expect(content.heading == "Today")
    #expect(content.almanac?.doLabel == "Good for")
    #expect(content.almanac?.chineseOnlyNote == "Shown in Chinese")
    #expect(content.previewTitle == "Today's Stems & Branches")
  }

  /// Like the 時辰 screen's title, the card's lunar date uses device time; the 東八區
  /// setting only governs 節氣 and festivals.
  @Test func todayCardLunarDateUsesDeviceTime() throws {
    let date = try localNoon(2026, 12, 7)
    #expect(TodayCardContent.make(date: date, language: .zhHant).lunarDate == date.lunarDateWithZodiac(language: .zhHant))
  }

  // MARK: Special day card

  @Test func jieqiCardHasArtworkAndPentad() throws {
    let date = try chinaNoon(2026, 12, 7)
    let chinese = try specialDayContent(on: date, language: .zhHant, kind: .jieqi)
    #expect(chinese.name == "大雪")
    #expect(chinese.artworkName == "daxue")
    #expect(chinese.pentad?.isEmpty == false)
    #expect(chinese.daysText == "今日")
    #expect(chinese.chineseOnlyNote == nil)

    let english = try specialDayContent(on: date, language: .en, kind: .jieqi)
    #expect(english.name == "Major Snow")
    #expect(english.daysText == "Today")
    #expect(english.chineseOnlyNote == "Shown in Chinese")
  }

  /// From the 節氣 list, Spanish gets the library's Spanish note, not the Chinese tip.
  @Test func jieqiListCardInSpanishUsesSpanishNotes() throws {
    let date = try localNoon(2026, 12, 7)
    let spanish = SpecialDayCardContent.make(jieqi: .majorSnow, startDate: date, daysUntil: 0, language: .es)
    #expect(spanish.chineseOnlyNote == nil)
    #expect(spanish.detail == LocalizedJieqiContentProvider(language: .es).detail(for: .majorSnow))
    #expect(spanish.detail != Jieqi.majorSnow.healthTip)

    let english = SpecialDayCardContent.make(jieqi: .majorSnow, startDate: date, daysUntil: 0, language: .en)
    #expect(english.chineseOnlyNote == "Shown in Chinese")
  }

  @Test func festivalCardNamesTheFestival() throws {
    let date = try chinaNoon(2027, 2, 6)
    let chinese = try specialDayContent(on: date, language: .zhHant, kind: .festival)
    #expect(chinese.name == "春節")
    #expect(chinese.artworkName == nil)
    let simplified = try specialDayContent(on: date, language: .zhHans, kind: .festival)
    #expect(simplified.name == "春节")
    let english = try specialDayContent(on: date, language: .en, kind: .festival)
    #expect(!english.name.contains("春"))
    #expect(english.chineseOnlyNote == nil)
  }

  // MARK: Hexagram card

  @Test func sovereignHexagramLines() throws {
    func lines(_ name: String) throws -> [Bool] {
      let hexagram = try #require(ShierPiguas.first { $0.chineseCharacter == name })
      return HexagramCardContent.lines(of: hexagram)
    }
    #expect(try lines("復") == [true, false, false, false, false, false])
    #expect(try lines("泰") == [true, true, true, false, false, false])
    #expect(try lines("乾") == Array(repeating: true, count: 6))
    #expect(try lines("姤") == [false, true, true, true, true, true])
    #expect(try lines("否") == [false, false, false, true, true, true])
    #expect(try lines("坤") == Array(repeating: false, count: 6))
    // Every one of the twelve has six lines.
    for hexagram in ShierPiguas {
      #expect(HexagramCardContent.lines(of: hexagram).count == 6)
    }
  }

  @Test func hexagramForTheMonth() throws {
    // 2026-12-07 is in the Gregorian December, 復; the lunar month is 十月 (坤).
    let date = try localNoon(2026, 12, 7)
    let solar = try #require(HexagramCardContent.make(date: date, reckoning: .solar, language: .zhHant))
    #expect(solar.name == "復")
    #expect(solar.number == 24)
    #expect(solar.gloss.isEmpty)
    let lunar = try #require(HexagramCardContent.make(date: date, reckoning: .lunar, language: .zhHant))
    #expect(lunar.name == "坤")
    #expect(lunar.monthText == "十月")

    let english = try #require(HexagramCardContent.make(date: date, reckoning: .solar, language: .en))
    #expect(english.name == "復")
    #expect(english.gloss == "Fù · Return")
    #expect(english.numberText == "Hexagram 24")
    #expect(english.monthText == "December")
  }

  // MARK: 建除 card

  @Test(arguments: [DisplayLanguage.zhHant, .zhHans, .en])
  func twelveGodCardRendersAPNG(_ language: DisplayLanguage) throws {
    let date = try localNoon(2026, 12, 7)
    let content = try #require(TwelveGodCardContent.make(date: date, language: language))
    try assertRenders(.twelveGod(content), named: "twelve-god-\(language.identifier)")
  }

  @Test func twelveGodCardInTraditionalChinese() throws {
    let date = try localNoon(2026, 12, 7)
    let god = try #require(date.twelveGod())
    let content = try #require(TwelveGodCardContent.make(date: date, language: .zhHant))
    #expect(content.name == god.localizedName(in: .zhHant))
    #expect(content.gloss.isEmpty)
    #expect(content.caption == "十二建除神")
    #expect(content.artworkName == god.pinYinWithoutAccent)
    #expect(content.lunarDate == date.lunarDateWithZodiac(language: .zhHant))
    #expect(content.almanac.doLabel == "宜")
    #expect(content.almanac.chineseOnlyNote == nil)
    #expect(ShareCard.twelveGod(content).title == content.name)
  }

  @Test func twelveGodCardInEnglishKeepsTheGlyph() throws {
    let date = try localNoon(2026, 12, 7)
    let god = try #require(date.twelveGod())
    let content = try #require(TwelveGodCardContent.make(date: date, language: .en))
    #expect(content.name == god.localizedName(in: DisplayLanguage.en.glyphLanguage))
    #expect(content.gloss == god.localizedName(in: .en))
    #expect(content.almanac.chineseOnlyNote == "Shown in Chinese")
  }

  // MARK: Share style picker

  @Test func pickerOffersTodayTwelveGodAndJieqi() throws {
    let date = try localNoon(2026, 12, 7)
    let options = ShareCardStyle.cards(for: date, language: .zhHant)
    #expect(options.map(\.style) == [.today, .twelveGod, .jieqi])
  }

  @Test func pickerJieqiCardMatchesTheMainScreenLine() throws {
    // 2026-12-10 is between 大雪 and 冬至: the line counts down to 冬至.
    let date = try localNoon(2026, 12, 10)
    let occurrence = try #require(date.displayedJieqi)
    let card = try #require(ShareCardStyle.jieqi.card(for: date, language: .zhHant))
    guard case .specialDay(let content) = card else {
      Issue.record("Expected a special-day card")
      return
    }
    #expect(content.kind == .jieqi)
    #expect(content.name == occurrence.jieqi.localizedName(in: .zhHant))
    #expect(content.artworkName == occurrence.jieqi.imageName)
  }

  @Test func artworkSheetCardsMatchTheirArt() throws {
    let date = try localNoon(2026, 12, 7)
    let god = try #require(date.twelveGod())
    guard case .twelveGod(let content) = SeasonalArtwork.twelveGod(god).card(on: date, language: .zhHant) else {
      Issue.record("Expected a 建除 card")
      return
    }
    #expect(content.artworkName == SeasonalArtwork.twelveGod(god).imageName)
    let jieqi = try #require(SeasonalArtwork.jieqi(on: date))
    #expect(jieqi.knowledgeRoute == .jieqiList)
    #expect(SeasonalArtwork.twelveGod(god).knowledgeRoute == .twelveGods)
  }

  // MARK: Share text

  @Test func messageCarriesTheAppStoreLink() throws {
    let date = try localNoon(2026, 12, 7)
    let card = ShareCard.today(.make(date: date, language: .zhHant))
    #expect(card.message.contains("https://apps.apple.com/app/id1530596254"))
    #expect(card.message.contains("天干地支"))
  }

  // MARK: Private

  private let pngSignature: [UInt8] = [0x89, 0x50, 0x4E, 0x47]

  private func localNoon(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
    let components = DateComponents(year: year, month: month, day: day, hour: 12)
    return try #require(Calendar.current.date(from: components))
  }

  /// Special days are reckoned in China time, so the test doesn't depend on the
  /// simulator's time zone: 大雪 2026 starts 7 Dec 11:52 China time, which is still
  /// 6 Dec in the Americas (where Xcode Cloud's simulators run).
  private func specialDayContent(on date: Date, language: DisplayLanguage, kind: SpecialDayKind) throws -> SpecialDayCardContent {
    let sources = SpecialDayCatalog.sources(customHolidays: [], timeZone: .chinaStandardTime, language: language)
    let match = try #require(date.specialDays(sources: sources).first { $0.kind == kind })
    return SpecialDayCardContent.make(day: match, daysUntil: 0, language: language, timeZone: .chinaStandardTime)
  }

  private func chinaNoon(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .chinaStandardTime
    return try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
  }

  private func specialDayCard(on date: Date, language: DisplayLanguage, kind: SpecialDayKind) throws -> ShareCard {
    .specialDay(try specialDayContent(on: date, language: language, kind: kind))
  }

  /// The card draws to a non-empty PNG 1080 x 1350 pixels in size.
  private func assertRenders(_ card: ShareCard, named name: String) throws {
    let data = try #require(ShareCardRenderer.pngData(for: card))
    #expect(!data.isEmpty)
    #expect(data.starts(with: pngSignature))
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 1080)
    #expect(image.height == 1350)

    if let directory = ProcessInfo.processInfo.environment["SHARE_CARD_SAMPLES_DIR"], !directory.isEmpty {
      let folder = URL(fileURLWithPath: directory, isDirectory: true)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try data.write(to: folder.appendingPathComponent("\(name).png"))
    }
  }
}
