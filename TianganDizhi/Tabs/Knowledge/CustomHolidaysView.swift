//
//  CustomHolidaysView.swift
//  TianganDizhi
//
//  Copyright © 2026 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI
import WidgetKit

// MARK: - CustomHolidaysView

/// 自訂節日: the user's own yearly days, shown in 節日曆 and the 節氣與節日 widget.
struct CustomHolidaysView: View {

  // MARK: Internal

  @Environment(\.bodyFont) var bodyFont
  @Environment(\.footnote) var footnote
  @Environment(\.displayLanguage) var displayLanguage
  @AppStorage(Constants.customHolidays, store: Constants.sharedUserDefault)
  var customHolidayData = Data()

  var body: some View {
    List {
      if holidays.isEmpty {
        Text("添加生日、紀念日等每年重複的日子，它們會顯示在節日曆和「節氣與節日」小組件中。")
          .font(footnote)
          .foregroundStyle(.secondary)
      }
      ForEach(holidays) { holiday in
        Button {
          editing = holiday
        } label: {
          row(holiday)
        }
        .buttonStyle(.plain)
      }
      .onDelete(perform: delete)

      Button {
        editing = CustomHoliday(day: RecurringDay(name: "", reckoning: .lunar, month: 1, day: 1))
      } label: {
        Label("添加自訂節日", systemImage: "plus")
          .font(bodyFont)
      }
    }
    .navigationTitle("自訂節日")
    .sheet(item: $editing) { holiday in
      NavigationStack {
        CustomHolidayEditor(
          holiday: holiday,
          isNew: !holidays.contains { $0.id == holiday.id },
          onSave: save,
          onDelete: { delete(id: holiday.id) }
        )
      }
    }
  }

  // MARK: Private

  @State private var editing: CustomHoliday?

  private var holidays: [CustomHoliday] {
    CustomHolidayStore.decode(customHolidayData)
  }

  private func row(_ holiday: CustomHoliday) -> some View {
    let next = RecurringDaySource(days: [holiday.day], timeZone: .solarTerm)
      .nextOccurrence(of: holiday.day, onOrAfter: .now)
    return HStack {
      VStack(alignment: .leading, spacing: 2) {
        Text(holiday.day.name)
          .font(bodyFont)
        Text(holiday.day.dateText(language: displayLanguage))
          .font(footnote)
          .foregroundStyle(.secondary)
      }
      Spacer()
      if let next {
        Text(Calendar.solarTerm.dateComponents([.day], from: Calendar.solarTerm.startOfDay(for: .now), to: next).day?.daysUntilText(language: displayLanguage) ?? "")
          .font(footnote)
          .foregroundStyle(.orange)
      }
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
  }

  private func save(_ holiday: CustomHoliday) {
    var list = holidays
    if let index = list.firstIndex(where: { $0.id == holiday.id }) {
      list[index] = holiday
    } else {
      list.append(holiday)
    }
    store(list)
  }

  private func delete(at offsets: IndexSet) {
    var list = holidays
    list.remove(atOffsets: offsets)
    store(list)
  }

  private func delete(id: UUID) {
    store(holidays.filter { $0.id != id })
  }

  private func store(_ list: [CustomHoliday]) {
    customHolidayData = CustomHolidayStore.encode(list)
    // Both widgets label days from SpecialDayCatalog.
    WidgetCenter.shared.reloadTimelines(ofKind: "SpecialDay")
    WidgetCenter.shared.reloadTimelines(ofKind: "CalendarWidget")
  }
}

// MARK: - CustomHolidayEditor

struct CustomHolidayEditor: View {

  // MARK: Lifecycle

  init(holiday: CustomHoliday, isNew: Bool, onSave: @escaping (CustomHoliday) -> Void, onDelete: @escaping () -> Void) {
    _draft = State(initialValue: holiday)
    self.isNew = isNew
    self.onSave = onSave
    self.onDelete = onDelete
  }

  // MARK: Internal

  var body: some View {
    Form {
      Section {
        TextField("名稱，如：媽媽生日", text: $draft.day.name)
        TextField("備註（選填）", text: $draft.day.detail)
      }

      Section {
        Picker("曆法", selection: $draft.day.reckoning) {
          Text("農曆").tag(RecurringDay.Reckoning.lunar)
          Text("公曆").tag(RecurringDay.Reckoning.gregorian)
        }
        #if !os(watchOS)
        .pickerStyle(.segmented)
        #endif

        Picker("月", selection: $draft.day.month) {
          ForEach(1...12, id: \.self) { month in
            Text(RecurringDay.monthText(month, reckoning: draft.day.reckoning, language: displayLanguage)).tag(month)
          }
        }

        Picker("日", selection: $draft.day.day) {
          ForEach(1...maxDay, id: \.self) { day in
            Text(RecurringDay.dayText(day, reckoning: draft.day.reckoning, language: displayLanguage)).tag(day)
          }
        }
      } footer: {
        Text(footerText)
      }

      #if !os(watchOS)
      Section {
        Toggle("提醒我", isOn: reminderEnabled)
        if draft.reminderMinutesBefore != nil {
          Picker("提醒時間", selection: reminderLeadTime) {
            Text("當天").tag(0)
            Text("提前一小時").tag(60)
            Text("提前一天").tag(1_440)
          }
        }
      } footer: {
        Text("啟用後會在下一次日期前發送通知。")
      }
      #endif

      if !isNew {
        Section {
          Button("刪除", role: .destructive) {
            onDelete()
            dismiss()
          }
        }
      }
    }
    .navigationTitle(isNew ? Text("添加自訂節日") : Text("編輯自訂節日"))
    #if !os(watchOS)
    .alert("通知權限未開啟", isPresented: $showingNotificationAlert) {
      Button("好", role: .cancel) { }
    } message: {
      Text("請在系統設置中允許天干地支傳送通知。")
    }
    #endif
    .onChange(of: draft.day.reckoning) { _, _ in
      draft.day.day = min(draft.day.day, maxDay)
    }
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("取消") { dismiss() }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("儲存") {
          draft.day.name = trimmedName
          onSave(draft)
          dismiss()
        }
        .disabled(trimmedName.isEmpty)
      }
    }
  }

  // MARK: Private

  @Environment(\.dismiss) private var dismiss
  @Environment(\.displayLanguage) private var displayLanguage
  @State private var draft: CustomHoliday
  #if !os(watchOS)
  @State private var showingNotificationAlert = false
  #endif
  private let isNew: Bool
  private let onSave: (CustomHoliday) -> Void
  private let onDelete: () -> Void

  private var trimmedName: String {
    draft.day.name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var maxDay: Int {
    draft.day.reckoning == .lunar ? 30 : 31
  }

  private var footerText: String {
    Self.footerText(for: draft.day, language: displayLanguage)
  }

  #if !os(watchOS)
  private var reminderEnabled: Binding<Bool> {
    Binding(
      get: { draft.reminderMinutesBefore != nil },
      set: { enabled in
        guard enabled else {
          draft.reminderMinutesBefore = nil
          return
        }
        draft.reminderMinutesBefore = draft.reminderMinutesBefore ?? 0
        let holidayID = draft.id
        Task {
          let authorized = await CustomHolidayReminderScheduler.requestAuthorization()
          guard draft.id == holidayID, draft.reminderMinutesBefore != nil else { return }
          if !authorized {
            draft.reminderMinutesBefore = nil
            showingNotificationAlert = true
          }
        }
      }
    )
  }

  private var reminderLeadTime: Binding<Int> {
    Binding(
      get: { draft.reminderMinutesBefore ?? 0 },
      set: { draft.reminderMinutesBefore = $0 }
    )
  }
  #endif

  /// The footer under the date pickers. The next date is written in
  /// Traditional Chinese for Chinese and in the current locale otherwise.
  static func footerText(for day: RecurringDay, language: DisplayLanguage, locale: Locale = .current, now: Date = .now) -> String {
    let bundle = language.localizationBundle
    var sentences = [String(localized: "\(day.dateText(language: language))，每年重複。", bundle: bundle, comment: "Custom holiday footer; %@ is the date, e.g. 農曆八月十五")]
    if let next = RecurringDaySource(days: [day], timeZone: .solarTerm).nextOccurrence(of: day, onOrAfter: now) {
      let formatLocale = language.isChinese ? Locale(identifier: "zh-Hant") : locale
      let nextText = next.formatted(.dateTime.year().month().day().locale(formatLocale))
      sentences.append(String(localized: "下次：\(nextText)。", bundle: bundle, comment: "Custom holiday footer; %@ is the next date it falls on"))
    }
    sentences.append(String(localized: "若當月沒有這一天（如農曆小月的三十、非閏年的2月29日），則在當月最後一天。", bundle: bundle))
    // Chinese punctuation carries its own space.
    return sentences.joined(separator: language.isChinese ? "" : " ")
  }
}

#Preview {
  NavigationStack {
    CustomHolidaysView()
  }
}
