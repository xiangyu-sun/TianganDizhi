import Foundation
import Testing
@testable import TianganDizhi

/// The rating prompt is asked for only after real use: several distinct days plus good
/// moments (or many days for widget-only users), once per version, 120 days apart.
@Suite struct ReviewPrompterTests {

  private let day: TimeInterval = 24 * 60 * 60
  // Noon UTC, so adding whole days stays on distinct calendar days in any time zone.
  private let start = Date(timeIntervalSince1970: 1_799_971_200 + 43_200)
  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
  }

  // MARK: Pure gate

  @Test func asksWhenEngaged() {
    #expect(gate(.init(activeDays: 3, moments: 3)))
  }

  @Test func notWithoutEnoughDaysOrMoments() {
    #expect(!gate(.init(activeDays: 2, moments: 10)))
    #expect(!gate(.init(activeDays: 9, moments: 2)))
    #expect(!gate(.init(activeDays: 0, moments: 0)))
  }

  @Test func loyalUsersNeedNoMoments() {
    #expect(gate(.init(activeDays: 10, moments: 0)))
    #expect(ReviewPrompter.shouldRequestReview(
      state: .init(activeDays: 10), now: start, currentVersion: "2.88.0", loyalOnly: true))
    // The fallback path alone never counts moments.
    #expect(!ReviewPrompter.shouldRequestReview(
      state: .init(activeDays: 5, moments: 9), now: start, currentVersion: "2.88.0", loyalOnly: true))
  }

  @Test func notTwiceForTheSameVersion() {
    #expect(!gate(.init(activeDays: 50, moments: 50, lastPromptedVersion: "2.88.0",
                        lastPromptDate: start.addingTimeInterval(-200 * day))))
  }

  @Test func newVersionStillWaitsForTheInterval() {
    let busy = ReviewPrompter.State(activeDays: 50, moments: 50, lastPromptedVersion: "2.87.0")
    #expect(!gate(.init(activeDays: busy.activeDays, moments: busy.moments, lastPromptedVersion: "2.87.0",
                        lastPromptDate: start.addingTimeInterval(-119 * day))))
    #expect(gate(.init(activeDays: busy.activeDays, moments: busy.moments, lastPromptedVersion: "2.87.0",
                       lastPromptDate: start.addingTimeInterval(-120 * day))))
  }

  @Test func notWithoutAVersion() {
    #expect(!ReviewPrompter.shouldRequestReview(
      state: .init(activeDays: 50, moments: 50), now: start, currentVersion: ""))
  }

  // MARK: Counters

  @Test func sameDayOpensCountOnce() throws {
    let defaults = try makeDefaults()
    var clock = start
    let prompter = makePrompter(defaults, clock: { clock })
    prompter.recordActiveDay()
    clock = start.addingTimeInterval(3600)
    prompter.recordActiveDay()
    prompter.recordActiveDay()
    #expect(prompter.state.activeDays == 1)
    clock = start.addingTimeInterval(day)
    prompter.recordActiveDay()
    #expect(prompter.state.activeDays == 2)
  }

  @Test func comingBackALaterDayIsOneMoment() throws {
    let defaults = try makeDefaults()
    var clock = start
    let prompter = makePrompter(defaults, clock: { clock })
    prompter.recordActiveDay()
    #expect(prompter.state.moments == 0)
    clock = start.addingTimeInterval(day)
    prompter.recordActiveDay()
    #expect(prompter.state.moments == 1)
    clock = start.addingTimeInterval(2 * day)
    prompter.recordActiveDay()
    #expect(prompter.state.moments == 1)
  }

  @Test func fullLifecycle() throws {
    let defaults = try makeDefaults()
    var clock = start
    let prompter = makePrompter(defaults, clock: { clock })
    for i in 0..<3 {
      clock = start.addingTimeInterval(Double(i) * day)
      prompter.recordActiveDay()
    }
    #expect(prompter.state.moments == 1)
    #expect(!prompter.shouldRequestReview())
    prompter.recordMoment()
    prompter.recordMoment()
    #expect(prompter.shouldRequestReview())

    prompter.markRequested()
    #expect(!prompter.shouldRequestReview())

    // A new version soon after is still held back; after 120 days it may ask again.
    clock = clock.addingTimeInterval(30 * day)
    let updated = makePrompter(defaults, clock: { clock }, version: "2.89.0")
    #expect(!updated.shouldRequestReview())
    clock = clock.addingTimeInterval(90 * day)
    #expect(updated.shouldRequestReview())
  }

  // MARK: Migration

  @Test func migratesOldLaunchCounters() throws {
    let defaults = try makeDefaults()
    defaults.set(40, forKey: Constants.reviewLaunchCount)
    defaults.set(start, forKey: Constants.reviewFirstLaunchDate)
    defaults.set("2.87.0", forKey: Constants.reviewLastPromptedVersion)
    let clock = start.addingTimeInterval(4 * day)
    let prompter = makePrompter(defaults, clock: { clock }, version: "2.88.0")
    // 40 launches over 5 calendar days is 5 active days, not 40.
    #expect(prompter.state.activeDays == 5)
    // Already asked before: nothing again until the interval has passed.
    #expect(prompter.state.lastPromptDate == clock)
    #expect(!prompter.shouldRequestReview())
  }

  @Test func migrationRunsOnce() throws {
    let defaults = try makeDefaults()
    defaults.set(5, forKey: Constants.reviewLaunchCount)
    defaults.set(start, forKey: Constants.reviewFirstLaunchDate)
    let prompter = makePrompter(defaults, clock: { start.addingTimeInterval(10 * day) })
    #expect(prompter.state.activeDays == 5)
    defaults.set(1, forKey: Constants.reviewActiveDays)
    #expect(prompter.state.activeDays == 1)
  }

  // MARK: Private

  private func gate(_ state: ReviewPrompter.State) -> Bool {
    ReviewPrompter.shouldRequestReview(state: state, now: start, currentVersion: "2.88.0")
  }

  private func makePrompter(_ defaults: UserDefaults, clock: @escaping () -> Date, version: String = "2.88.0") -> ReviewPrompter {
    ReviewPrompter(defaults: defaults, now: clock, calendar: calendar, appVersion: version)
  }

  private func makeDefaults() throws -> UserDefaults {
    let name = "ReviewPrompterTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defaults.removePersistentDomain(forName: name)
    return defaults
  }
}
