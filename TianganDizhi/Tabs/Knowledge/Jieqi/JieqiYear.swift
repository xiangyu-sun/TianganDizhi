//
//  JieqiYear.swift
//  TianganDizhi
//
//  The 24 solar terms of one calendar year, for the 節氣 gallery and detail pages.
//  Compiled into the app and the watch app.
//

import ChineseAstrologyCalendar
import Combine
import Foundation
import SwiftUI

// MARK: - JieqiEntry

/// A solar term and the calendar day it starts on.
struct JieqiEntry: Hashable, Identifiable {
  let jieqi: Jieqi
  /// Midnight, in the calendar's time zone, of the term's start day.
  let day: Date

  var id: Jieqi { jieqi }
}

// MARK: - JieqiYear

enum JieqiYear {

  /// The 24 terms that start in `year`, in traditional order (立春 first, 大寒 last).
  ///
  /// Days are reckoned in `calendar`'s time zone, which is `Calendar.solarTerm`
  /// (the 使用東八區 setting) unless a test passes its own. `day` is normalised to
  /// the start of that day: the library's `JieqiOccurrence.startDate` keeps the
  /// time of day of the date it was asked from, which prints a day early or late in
  /// other time zones.
  static func entries(year: Int, calendar: Calendar = .solarTerm) -> [JieqiEntry] {
    let timeZone = calendar.timeZone
    guard
      var day = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
      let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1))
    else { return [] }

    var result: [JieqiEntry] = []
    result.reserveCapacity(24)
    while day < end {
      if day.isJieqiDay(in: timeZone), let jieqi = day.jieqi(in: timeZone) {
        result.append(JieqiEntry(jieqi: jieqi, day: calendar.startOfDay(for: day)))
      }
      guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
      day = next
    }
    return result.sorted { $0.jieqi.traditionalOrder < $1.jieqi.traditionalOrder }
  }

  /// Which of `jieqi`'s three 候 (0, 1 or 2) is under way at `now`, or `nil` when
  /// `jieqi` is not the term in effect.
  ///
  /// The sun's longitude is instant-based, while the term in effect is day-aligned
  /// (the whole start day belongs to the new term). Before the crossing instant on
  /// that day the longitude still belongs to the previous term, so the first 候 is
  /// reported instead.
  static func activePentadIndex(for jieqi: Jieqi, now: Date) -> Int? {
    guard now.jieqiDayAligned == jieqi else { return nil }
    let pentad = Pentad(longitude: now.solarLongitude)
    return pentad.jieqi == jieqi ? pentad.index : 0
  }

  /// A start day as text: "12月21日" in Chinese, "Dec 21" otherwise, on the
  /// calendar day of the solar-term time zone.
  static func dayText(_ date: Date, language: DisplayLanguage, timeZone: TimeZone = .solarTerm) -> String {
    let locale = Locale(identifier: language.identifier)
    let style = language.isChinese
      ? Date.FormatStyle(locale: locale, timeZone: timeZone).month().day()
      : Date.FormatStyle(locale: locale, timeZone: timeZone).month(.abbreviated).day()
    return date.formatted(style)
  }
}

// MARK: - JieqiYearModel

/// The year's terms and "now", rebuilt when the time zone setting, the day or the
/// app's foreground state changes (see `View.refreshingJieqiYear(_:)`).
final class JieqiYearModel: ObservableObject {

  // MARK: Lifecycle

  init(now: Date = .now) {
    self.now = now
    rebuild()
  }

  // MARK: Internal

  @Published private(set) var now: Date
  @Published private(set) var entries: [JieqiEntry] = []

  /// The term in effect today (the whole start day belongs to the new term).
  var current: Jieqi? { now.jieqiDayAligned }

  /// The next term after today.
  var next: JieqiOccurrence? { now.nextJieqiDayAligned }

  func refresh(_ date: Date = .now) {
    now = date
    rebuild()
  }

  /// This year's start day of `jieqi`.
  func day(of jieqi: Jieqi) -> Date? {
    entries.first { $0.jieqi == jieqi }?.day
  }

  /// Days until `jieqi` begins, for the term that comes next; `nil` for every other.
  func daysUntil(_ jieqi: Jieqi) -> Int? {
    guard let next, next.jieqi == jieqi else { return nil }
    return next.days(from: now, calendar: .solarTerm)
  }

  /// The occurrence a share card shows: the term in effect, or the term's next start.
  func shareOccurrence(of jieqi: Jieqi) -> (startDate: Date, daysUntil: Int)? {
    if jieqi == current, let occurrence = now.currentJieqiDayAligned {
      return (occurrence.startDate, 0)
    }
    guard let occurrence = jieqi.nextOccurrence(after: now, timeZone: .solarTerm) else { return nil }
    return (occurrence.startDate, max(0, occurrence.days(from: now, calendar: .solarTerm)))
  }

  // MARK: Private

  private var cacheKey: String?

  private func rebuild() {
    let calendar = Calendar.solarTerm
    let year = calendar.component(.year, from: now)
    let key = "\(year) \(calendar.timeZone.identifier)"
    guard key != cacheKey else { return }
    cacheKey = key
    entries = JieqiYear.entries(year: year, calendar: calendar)
  }
}

// MARK: - Refresh triggers

private struct JieqiYearRefresh: ViewModifier {
  @ObservedObject var model: JieqiYearModel
  @Environment(\.scenePhase) private var scenePhase
  @AppStorage(Constants.useGTM8, store: Constants.sharedUserDefault) private var useGTM8 = false

  func body(content: Content) -> some View {
    content
      .onAppear { model.refresh() }
      .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in model.refresh() }
      .onChange(of: scenePhase) { _, phase in
        if phase == .active { model.refresh() }
      }
      .onChange(of: useGTM8) { _, _ in model.refresh() }
  }
}

extension View {
  /// Keeps `model` in step with the day, the foreground state and 使用東八區.
  func refreshingJieqiYear(_ model: JieqiYearModel) -> some View {
    modifier(JieqiYearRefresh(model: model))
  }
}
