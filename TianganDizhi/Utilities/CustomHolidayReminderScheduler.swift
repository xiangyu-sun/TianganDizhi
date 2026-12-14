import ChineseAstrologyCalendar
import Foundation
import UserNotifications

/// Schedules local reminders for the user's next recurring custom holidays.
/// The next four occurrences are queued so yearly reminders continue even when
/// the app is not opened on the holiday itself.
enum CustomHolidayReminderScheduler {
  private static let identifierPrefix = "custom-holiday-reminder."
  private static let pendingLimit = 60
  private static let occurrencesPerHoliday = 4

  static func requestAuthorization() async -> Bool {
    let center = UNUserNotificationCenter.current()
    let settings = await center.notificationSettings()
    switch settings.authorizationStatus {
    case .authorized, .provisional:
      return true
#if os(iOS)
    case .ephemeral:
      return true
#endif
    case .notDetermined:
      return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    case .denied:
      return false
    @unknown default:
      return false
    }
  }

  static func reschedule(_ holidays: [CustomHoliday], now: Date = .now) async {
    let center = UNUserNotificationCenter.current()
    let pending = await center.pendingNotificationRequests()
    let oldIdentifiers = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
    center.removePendingNotificationRequests(withIdentifiers: oldIdentifiers)

    let settings = await center.notificationSettings()
    guard allowsNotifications(settings.authorizationStatus) else { return }

    let calendar = Calendar.solarTerm
    var reminders: [(date: Date, request: UNNotificationRequest)] = []
    for holiday in holidays {
      guard let leadMinutes = holiday.reminderMinutesBefore else { continue }
      let source = RecurringDaySource(days: [holiday.day], timeZone: calendar.timeZone)
      var searchDate = now

      for _ in 0 ..< occurrencesPerHoliday {
        guard let occurrence = source.nextOccurrence(of: holiday.day, onOrAfter: searchDate) else { break }
        guard let fireDate = calendar.date(byAdding: .minute, value: -leadMinutes, to: occurrence) else { break }

        if fireDate > now {
          var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
          components.calendar = calendar
          components.timeZone = calendar.timeZone
          let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
          let content = UNMutableNotificationContent()
          content.title = holiday.day.name
          content.body = occurrence.formatted(
            .dateTime.year().month(.wide).day().locale(Locale(identifier: DisplayLanguage.app.identifier)))
          content.sound = .default

          let identifier = "\(identifierPrefix)\(holiday.id.uuidString).\(Int(occurrence.timeIntervalSince1970))"
          let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
          reminders.append((fireDate, request))
        }

        guard let nextSearchDate = calendar.date(byAdding: .day, value: 1, to: occurrence) else { break }
        searchDate = nextSearchDate
      }
    }

    for reminder in reminders.sorted(by: { $0.date < $1.date }).prefix(pendingLimit) {
      try? await center.add(reminder.request)
    }
  }

  private static func allowsNotifications(_ status: UNAuthorizationStatus) -> Bool {
    switch status {
    case .authorized, .provisional:
      return true
#if os(iOS)
    case .ephemeral:
      return true
#endif
    case .notDetermined, .denied:
      return false
    @unknown default:
      return false
    }
  }
}
