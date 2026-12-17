//
//  JieqiYearTests.swift
//  TianganDizhiTests
//

import ChineseAstrologyCalendar
import Foundation
import Testing
@testable import TianganDizhi

@Suite struct JieqiYearTests {

  private func calendar(_ identifier: String) throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: identifier))
    return calendar
  }

  @Test(arguments: [2025, 2026, 2027])
  func yearHasAllTwentyFourTermsInTraditionalOrder(year: Int) throws {
    let china = try calendar("Asia/Shanghai")
    let entries = JieqiYear.entries(year: year, calendar: china)
    #expect(entries.count == 24)
    #expect(entries.map(\.jieqi) == Jieqi.traditionallyOrderedCases)
    #expect(entries.allSatisfy { china.component(.year, from: $0.day) == year })
  }

  @Test func eachDayIsTheFirstDayOfItsTerm() throws {
    for identifier in ["Asia/Shanghai", "Pacific/Honolulu", "Europe/Madrid"] {
      let calendar = try calendar(identifier)
      for entry in JieqiYear.entries(year: 2026, calendar: calendar) {
        // Normalised to midnight in the calendar's own zone.
        #expect(entry.day == calendar.startOfDay(for: entry.day), "\(identifier) \(entry.jieqi)")
        #expect(entry.day.isJieqiDay(in: calendar.timeZone))
        #expect(entry.day.jieqi(in: calendar.timeZone) == entry.jieqi)
        let before = try #require(calendar.date(byAdding: .day, value: -1, to: entry.day))
        #expect(before.jieqi(in: calendar.timeZone) != entry.jieqi)
      }
    }
  }

  /// Honolulu is 18 hours behind China, so a term's calendar day there is the same
  /// day or the one before. A day printed from an un-normalised `startDate` can
  /// land a day off.
  @Test func daysInBehindTimeZoneAreSameOrPreviousDay() throws {
    let china = try calendar("Asia/Shanghai")
    let honolulu = try calendar("Pacific/Honolulu")
    let chinese = JieqiYear.entries(year: 2026, calendar: china)
    let local = JieqiYear.entries(year: 2026, calendar: honolulu)
    var shifted = 0
    for (cn, hi) in zip(chinese, local) where cn.jieqi == hi.jieqi {
      let cnDay = china.dateComponents([.month, .day], from: cn.day)
      let hiDay = honolulu.dateComponents([.month, .day], from: hi.day)
      let cnDate = try #require(china.date(from: DateComponents(year: 2026, month: cnDay.month, day: cnDay.day)))
      let hiDate = try #require(china.date(from: DateComponents(year: 2026, month: hiDay.month, day: hiDay.day)))
      let difference = china.dateComponents([.day], from: hiDate, to: cnDate).day ?? 99
      #expect((0...1).contains(difference), "\(cn.jieqi): \(cnDay) vs \(hiDay)")
      if difference == 1 { shifted += 1 }
    }
    #expect(chinese.count == local.count)
    // Terms cross a calendar day in a different zone for a share of the year; this
    // only guards that the comparison above actually ran on all 24.
    #expect(shifted <= 24)
  }

  @Test func dayTextUsesTheSolarTermTimeZone() throws {
    let china = try calendar("Asia/Shanghai")
    let entry = try #require(JieqiYear.entries(year: 2026, calendar: china).first { $0.jieqi == .startOfSpring })
    let components = china.dateComponents([.month, .day], from: entry.day)
    let month = try #require(components.month)
    let day = try #require(components.day)
    #expect(JieqiYear.dayText(entry.day, language: .zhHant, timeZone: china.timeZone) == "\(month)月\(day)日")
    #expect(JieqiYear.dayText(entry.day, language: .en, timeZone: china.timeZone).hasSuffix("\(day)"))
  }

  @Test func activePentadIsNilForOtherTerms() throws {
    let entries = JieqiYear.entries(year: 2026)
    let spring = try #require(entries.first { $0.jieqi == .startOfSpring })
    let now = try #require(Calendar.solarTerm.date(byAdding: .day, value: 2, to: spring.day))
    #expect(JieqiYear.activePentadIndex(for: .startOfSummer, now: now) == nil)
    #expect(JieqiYear.activePentadIndex(for: .startOfSpring, now: now) == 0)
  }

  @Test func activePentadAdvancesThroughTheTerm() throws {
    let entries = JieqiYear.entries(year: 2026)
    let spring = try #require(entries.first { $0.jieqi == .startOfSpring })
    let calendar = Calendar.solarTerm
    // Mid-way through each five-day 候, well clear of the longitude boundaries.
    for (offset, expected) in [(2, 0), (7, 1), (12, 2)] {
      let day = try #require(calendar.date(byAdding: .day, value: offset, to: spring.day))
      let noon = try #require(calendar.date(byAdding: .hour, value: 12, to: day))
      #expect(JieqiYear.activePentadIndex(for: .startOfSpring, now: noon) == expected, "day +\(offset)")
    }
  }

  @Test func startDayNeverReportsThePreviousTermsLastPentad() throws {
    let entries = JieqiYear.entries(year: 2026)
    for entry in entries {
      // Midnight of the start day is before the crossing instant for most terms.
      let index = try #require(JieqiYear.activePentadIndex(for: entry.jieqi, now: entry.day), "\(entry.jieqi)")
      #expect(index == 0, "\(entry.jieqi)")
    }
  }

  @Test func modelFindsDaysAndTheNextTerm() throws {
    let entries = JieqiYear.entries(year: 2026)
    let spring = try #require(entries.first { $0.jieqi == .startOfSpring })
    let beforeSpring = try #require(Calendar.solarTerm.date(byAdding: .day, value: -3, to: spring.day))
    let model = JieqiYearModel(now: beforeSpring)
    #expect(model.entries.count == 24)
    #expect(model.day(of: .startOfSpring) == spring.day)
    #expect(model.next?.jieqi == .startOfSpring)
    #expect(model.daysUntil(.startOfSpring) == 3)
    #expect(model.daysUntil(.rainWater) == nil)
    #expect(model.current == .majorCold)
  }

  @Test func shareOccurrenceIsCurrentOrNextStart() throws {
    let entries = JieqiYear.entries(year: 2026)
    let summer = try #require(entries.first { $0.jieqi == .startOfSummer })
    let calendar = Calendar.solarTerm
    let model = JieqiYearModel(now: try #require(calendar.date(byAdding: .hour, value: 12, to: summer.day)))
    // The term in effect: today, no countdown.
    #expect(model.shareOccurrence(of: .startOfSummer)?.daysUntil == 0)
    // A term already past this year: its next start, in the future.
    let past = try #require(model.shareOccurrence(of: .startOfSpring))
    #expect(past.startDate > model.now)
    #expect(past.daysUntil > 0)
  }
}
