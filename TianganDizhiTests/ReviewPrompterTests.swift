import Foundation
import Testing
@testable import TianganDizhi

/// The review prompt is asked for only after real use: enough launches, enough
/// days, never the first launch, once per app version.
@Suite struct ReviewPrompterTests {

  private let day: TimeInterval = 24 * 60 * 60
  private let start = Date(timeIntervalSince1970: 1_800_000_000)

  // MARK: Pure gate

  @Test func asksOnceLaunchesAndDaysAreMet() {
    #expect(ReviewPrompter.shouldRequestReview(
      launchCount: 5, firstLaunchDate: start, now: start.addingTimeInterval(3 * day),
      lastPromptedVersion: nil, currentVersion: "2.85.0"))
  }

  @Test(arguments: [0, 1, 4])
  func notBeforeEnoughLaunches(launches: Int) {
    #expect(!ReviewPrompter.shouldRequestReview(
      launchCount: launches, firstLaunchDate: start, now: start.addingTimeInterval(30 * day),
      lastPromptedVersion: nil, currentVersion: "2.85.0"))
  }

  @Test func notBeforeThreeDays() {
    #expect(!ReviewPrompter.shouldRequestReview(
      launchCount: 50, firstLaunchDate: start, now: start.addingTimeInterval(3 * day - 1),
      lastPromptedVersion: nil, currentVersion: "2.85.0"))
  }

  @Test func notWithoutAFirstLaunchDate() {
    #expect(!ReviewPrompter.shouldRequestReview(
      launchCount: 50, firstLaunchDate: nil, now: start,
      lastPromptedVersion: nil, currentVersion: "2.85.0"))
  }

  @Test func notTwiceForTheSameVersion() {
    #expect(!ReviewPrompter.shouldRequestReview(
      launchCount: 50, firstLaunchDate: start, now: start.addingTimeInterval(30 * day),
      lastPromptedVersion: "2.85.0", currentVersion: "2.85.0"))
  }

  @Test func asksAgainForANewVersion() {
    #expect(ReviewPrompter.shouldRequestReview(
      launchCount: 50, firstLaunchDate: start, now: start.addingTimeInterval(30 * day),
      lastPromptedVersion: "2.85.0", currentVersion: "2.86.0"))
  }

  @Test func notWithoutAVersion() {
    #expect(!ReviewPrompter.shouldRequestReview(
      launchCount: 50, firstLaunchDate: start, now: start.addingTimeInterval(30 * day),
      lastPromptedVersion: nil, currentVersion: ""))
  }

  // MARK: Counters

  @Test func countsLaunchesAndKeepsTheFirstDate() throws {
    let defaults = try makeDefaults()
    var clock = start
    let prompter = ReviewPrompter(defaults: defaults, now: { clock }, appVersion: "2.85.0")
    prompter.recordLaunch()
    clock = start.addingTimeInterval(day)
    prompter.recordLaunch()
    #expect(defaults.integer(forKey: Constants.reviewLaunchCount) == 2)
    #expect(defaults.object(forKey: Constants.reviewFirstLaunchDate) as? Date == start)
  }

  @Test func neverOnTheFirstLaunch() throws {
    let defaults = try makeDefaults()
    let prompter = ReviewPrompter(defaults: defaults, now: { start }, appVersion: "2.85.0")
    prompter.recordLaunch()
    #expect(!prompter.shouldRequestReview())
  }

  @Test func fullLifecycle() throws {
    let defaults = try makeDefaults()
    var clock = start
    let prompter = ReviewPrompter(defaults: defaults, now: { clock }, appVersion: "2.85.0")
    for _ in 0..<5 { prompter.recordLaunch() }
    // Five launches on one day: still too early.
    #expect(!prompter.shouldRequestReview())

    clock = start.addingTimeInterval(3 * day)
    prompter.recordLaunch()
    #expect(prompter.shouldRequestReview())

    prompter.markRequested()
    #expect(!prompter.shouldRequestReview())
    #expect(defaults.string(forKey: Constants.reviewLastPromptedVersion) == "2.85.0")

    // An update to a new version may ask once more.
    let updated = ReviewPrompter(defaults: defaults, now: { clock }, appVersion: "2.86.0")
    #expect(updated.shouldRequestReview())
  }

  // MARK: Private

  private func makeDefaults() throws -> UserDefaults {
    let name = "ReviewPrompterTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defaults.removePersistentDomain(forName: name)
    return defaults
  }
}
