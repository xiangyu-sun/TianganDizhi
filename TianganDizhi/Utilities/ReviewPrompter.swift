//
//  ReviewPrompter.swift
//  TianganDizhi
//
//  Copyright © 2026 孙翔宇. All rights reserved.
//

import Foundation

// MARK: - ReviewPrompter

/// Decides when the app may ask for an App Store review.
///
/// The system caps the prompt itself, so this only keeps it for people who have
/// actually used the app: at least `minimumLaunches` launches and
/// `minimumDays` days since the first one, never on the first launch, and at
/// most once per app version. The counters live in the shared defaults.
///
/// The decision (`shouldRequestReview(launchCount:…)`) is a pure function; the
/// instance methods only read and write the counters, with the clock, version and
/// defaults injected so tests can drive them.
struct ReviewPrompter {

  // MARK: Lifecycle

  init(
    defaults: UserDefaults? = Constants.sharedUserDefault,
    now: @escaping () -> Date = { Date() },
    appVersion: String = ReviewPrompter.currentAppVersion)
  {
    self.defaults = defaults ?? .standard
    self.now = now
    self.appVersion = appVersion
  }

  // MARK: Internal

  static let minimumLaunches = 5
  static let minimumDays = 3

  static var currentAppVersion: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
  }

  /// The gate. Pure: everything it looks at is a parameter.
  static func shouldRequestReview(
    launchCount: Int,
    firstLaunchDate: Date?,
    now: Date,
    lastPromptedVersion: String?,
    currentVersion: String)
    -> Bool
  {
    guard launchCount > 1, launchCount >= minimumLaunches else { return false }
    guard let firstLaunchDate else { return false }
    let elapsed = now.timeIntervalSince(firstLaunchDate)
    guard elapsed >= TimeInterval(minimumDays) * 24 * 60 * 60 else { return false }
    guard !currentVersion.isEmpty, lastPromptedVersion != currentVersion else { return false }
    return true
  }

  /// Counts one launch; the first one also stamps the first-launch date.
  func recordLaunch() {
    if defaults.object(forKey: Constants.reviewFirstLaunchDate) == nil {
      defaults.set(now(), forKey: Constants.reviewFirstLaunchDate)
    }
    defaults.set(launchCount + 1, forKey: Constants.reviewLaunchCount)
  }

  /// Whether this is a good time to ask, given the counters.
  func shouldRequestReview() -> Bool {
    Self.shouldRequestReview(
      launchCount: launchCount,
      firstLaunchDate: defaults.object(forKey: Constants.reviewFirstLaunchDate) as? Date,
      now: now(),
      lastPromptedVersion: defaults.string(forKey: Constants.reviewLastPromptedVersion),
      currentVersion: appVersion)
  }

  /// Remember that this version has been asked, so it is not asked again.
  func markRequested() {
    defaults.set(appVersion, forKey: Constants.reviewLastPromptedVersion)
  }

  // MARK: Private

  private let defaults: UserDefaults
  private let now: () -> Date
  private let appVersion: String

  private var launchCount: Int {
    defaults.integer(forKey: Constants.reviewLaunchCount)
  }
}
