//
//  ReviewPrompter.swift
//  TianganDizhi
//
//  Copyright © 2026 孙翔宇. All rights reserved.
//

import Foundation
import SwiftUI

// MARK: - ReviewPrompter

/// Decides when the app may ask for an App Store rating.
///
/// The system caps the prompt itself, so this only keeps it for people who have used the app:
/// - on `minimumActiveDays` separate calendar days (repeat opens on one day count once) **and**
///   `minimumMoments` good moments (a 節氣 or 卦 screen read for a while, a share, coming back
///   a day after onboarding); or, for people who mostly live in widgets and the watch,
///   `loyalActiveDays` active days with no moments at all;
/// - at most once per app version, and never within `minimumInterval` of the last ask.
///
/// The decision (`shouldRequestReview(state:…)`) is a pure function; the instance only reads and
/// writes the counters in the shared defaults, with clock, calendar, version and defaults
/// injected so tests can drive it.
struct ReviewPrompter {

  // MARK: Lifecycle

  init(
    defaults: UserDefaults? = Constants.sharedUserDefault,
    now: @escaping () -> Date = { Date() },
    calendar: Calendar = .current,
    appVersion: String = ReviewPrompter.currentAppVersion)
  {
    self.defaults = defaults ?? .standard
    self.now = now
    self.calendar = calendar
    self.appVersion = appVersion
  }

  // MARK: Internal

  struct State: Equatable {
    var activeDays = 0
    var moments = 0
    var lastPromptedVersion: String?
    var lastPromptDate: Date?
  }

  static let minimumActiveDays = 3
  static let minimumMoments = 3
  static let loyalActiveDays = 10
  static let minimumInterval: TimeInterval = 120 * 24 * 60 * 60

  /// Posted when a moment worth asking after has just happened (a detail screen was closed).
  static let momentNotification = Notification.Name("ReviewPrompter.moment")

  static var currentAppVersion: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
  }

  /// The gate. Pure: everything it looks at is a parameter. `loyalOnly` is the fallback for
  /// people who don't produce moments: it ignores them.
  static func shouldRequestReview(
    state: State,
    now: Date,
    currentVersion: String,
    loyalOnly: Bool = false)
    -> Bool
  {
    guard !currentVersion.isEmpty, state.lastPromptedVersion != currentVersion else { return false }
    if let last = state.lastPromptDate, now.timeIntervalSince(last) < minimumInterval { return false }
    let loyal = state.activeDays >= loyalActiveDays
    let engaged = state.activeDays >= minimumActiveDays && state.moments >= minimumMoments
    return loyalOnly ? loyal : (engaged || loyal)
  }

  var state: State {
    migrateLegacyCountersIfNeeded()
    return State(
      activeDays: defaults.integer(forKey: Constants.reviewActiveDays),
      moments: defaults.integer(forKey: Constants.reviewMoments),
      lastPromptedVersion: defaults.string(forKey: Constants.reviewLastPromptedVersion),
      lastPromptDate: defaults.object(forKey: Constants.reviewLastPromptDate) as? Date)
  }

  /// Counts the app coming to the foreground. Repeat opens on the same day count once, so
  /// relaunches and extra windows don't look like days of use. Coming back on a later day
  /// than the first is itself a good moment (once).
  func recordActiveDay() {
    let current = state
    let today = now()
    if let last = defaults.object(forKey: Constants.reviewLastActiveDay) as? Date,
       calendar.isDate(last, inSameDayAs: today)
    {
      return
    }
    defaults.set(today, forKey: Constants.reviewLastActiveDay)
    defaults.set(current.activeDays + 1, forKey: Constants.reviewActiveDays)
    if current.activeDays == 1 {
      defaults.set(current.moments + 1, forKey: Constants.reviewMoments)
    }
  }

  /// Counts a moment where the app just did something for the person. `announce` also tells
  /// the UI it is a calm point to ask (not while a share sheet is open, so shares don't).
  func recordMoment(announce: Bool = false) {
    defaults.set(state.moments + 1, forKey: Constants.reviewMoments)
    if announce { NotificationCenter.default.post(name: Self.momentNotification, object: nil) }
  }

  func shouldRequestReview(loyalOnly: Bool = false) -> Bool {
    Self.shouldRequestReview(state: state, now: now(), currentVersion: appVersion, loyalOnly: loyalOnly)
  }

  /// Remember the ask: this version isn't asked again, and nothing for `minimumInterval`.
  func markRequested() {
    defaults.set(appVersion, forKey: Constants.reviewLastPromptedVersion)
    defaults.set(now(), forKey: Constants.reviewLastPromptDate)
  }

  // MARK: Private

  private let defaults: UserDefaults
  private let now: () -> Date
  private let calendar: Calendar
  private let appVersion: String

  /// Folds the old launch counters into active days, once. Launches overstate days, so the
  /// count is capped by the days since the first launch. An old ask has no date, so it is
  /// dated now: people already asked aren't asked again for `minimumInterval`.
  private func migrateLegacyCountersIfNeeded() {
    guard !defaults.bool(forKey: Constants.reviewMigrated) else { return }
    defaults.set(true, forKey: Constants.reviewMigrated)
    let launches = defaults.integer(forKey: Constants.reviewLaunchCount)
    if launches > 0, let first = defaults.object(forKey: Constants.reviewFirstLaunchDate) as? Date {
      let days = max(calendar.dateComponents([.day], from: calendar.startOfDay(for: first), to: calendar.startOfDay(for: now())).day ?? 0, 0) + 1
      defaults.set(max(defaults.integer(forKey: Constants.reviewActiveDays), min(launches, days)), forKey: Constants.reviewActiveDays)
    }
    if defaults.string(forKey: Constants.reviewLastPromptedVersion) != nil,
       defaults.object(forKey: Constants.reviewLastPromptDate) == nil
    {
      defaults.set(now(), forKey: Constants.reviewLastPromptDate)
    }
  }
}

// MARK: - Moment hook

#if !os(watchOS)
extension View {
  /// Counts a good moment when this screen has been on screen for `seconds` and is then
  /// closed, and tells the app it is a calm time to ask for a rating.
  func reviewMomentOnClose(after seconds: TimeInterval = 20) -> some View {
    modifier(ReviewMomentOnClose(seconds: seconds))
  }
}

private struct ReviewMomentOnClose: ViewModifier {
  let seconds: TimeInterval
  @State private var appeared: Date?

  func body(content: Content) -> some View {
    content
      .onAppear { appeared = Date() }
      .onDisappear {
        defer { appeared = nil }
        guard let appeared, Date().timeIntervalSince(appeared) >= seconds else { return }
        ReviewPrompter().recordMoment(announce: true)
      }
  }
}
#endif
