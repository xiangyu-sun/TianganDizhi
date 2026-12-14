//
//  JIeqiListView.swift
//  TianganDizhi
//
//  Created by 孙翔宇 on 10/8/21.
//  Copyright © 2021 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - JieqiListView

struct JieqiListView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var currentDate = Date.now
  @AppStorage(Constants.useGTM8, store: Constants.sharedUserDefault) private var useGTM8 = false
  @Environment(\.displayLanguage) private var displayLanguage

  private var currentJieqi: Jieqi? { currentDate.jieqiDayAligned }
  private var nextJieqiOccurrence: JieqiOccurrence? { currentDate.nextJieqiDayAligned }

  var body: some View {
    ScrollViewReader { proxy in
      List {
        // The seasonal-health notes below exist only in Chinese.
        if !displayLanguage.isChinese {
          ChineseOnlyCaption()
            .listRowInsets(EdgeInsets())
        }
        ForEach(Jieqi.allCases, id: \.self) { jieqi in
          JieqiCell(
            jieqi: jieqi,
            isCurrent: jieqi == currentJieqi,
            daysUntil: nextJieqiOccurrence?.jieqi == jieqi ? nextJieqiOccurrence.map { $0.days(from: currentDate, calendar: .solarTerm) } : nil
          )
          .id(jieqi)
        }
      }
    .onAppear {
      let now = Date.now
      currentDate = now
      if let current = now.jieqiDayAligned {
          proxy.scrollTo(current, anchor: .center)
        }
      }
    .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
      currentDate = .now
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active { currentDate = .now }
    }
    .onChange(of: useGTM8) { _, _ in currentDate = .now }
    }
    #if os(iOS) || os(macOS)
    .toolbar {
      ShareCardToolbarItem(card: shareCard, language: displayLanguage)
    }
    #endif
  }

  #if os(iOS) || os(macOS)
  /// The term the 時辰 tab shows (`displayedJieqi`): the one that began today, or the next
  /// to come. It can differ from the row the list highlights, which is the term in effect.
  private var shareCard: ShareCard? {
    let now = currentDate
    guard let occurrence = now.displayedJieqi else { return nil }
    return .specialDay(.make(
      jieqi: occurrence.jieqi,
      startDate: occurrence.startDate,
      daysUntil: max(0, occurrence.days(from: now, calendar: .solarTerm)),
      language: displayLanguage))
  }
  #endif
}

#Preview {
  JieqiListView()
}
