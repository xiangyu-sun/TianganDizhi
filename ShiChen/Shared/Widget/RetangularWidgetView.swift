//
//  RetangularWidgetView.swift
//  TianganDizhi
//
//  Created by Xiangyu Sun on 26/6/22.
//  Copyright © 2022 孙翔宇. All rights reserved.
//

import Astral
import ChineseAstrologyCalendar
import SwiftUI
import WidgetKit

// MARK: - RetangularWidgetView

extension Date {
  var nextJieJiWithinOneDay: String? {
    if let jieqi = Jieqi.current {
      let nextDate = preciseNextSolarTermDate()

      let interval = nextDate.timeIntervalSince(Date())
      let days = Int(ceil(interval / 86_400)) // floor of full days

      if days < 1 {
        return jieqi.localizedName(in: DisplayLanguage.app)
      }
    }
    return nil
  }
}

struct RetangularWidgetView: View {
  @Environment(\.displayLanguage) private var displayLanguage
  let date: Date
  
  var god: String {
    date.twelveGod().map { (displayLanguage.isChinese ? "·" : " · ") + $0.localizedName(in: displayLanguage) } ?? ""
  }

  var body: some View {
    let shichen = date.shichen

    if displayLanguage.isChinese {
      HStack {
        Text(date.compactLunarDate(language: displayLanguage) + (date.nextJieJiWithinOneDay.map { "·" + $0 } ?? "") + god)
          .font(.body)

        VStack() {
          Text(shichen?.dizhi.localizedHourName(in: displayLanguage) ?? "" )
        }
          .font(.headline)
      }
      .widgetAccentable()
    } else {
      // English names are several times wider than the glyphs. Side by side they wrapped
      // to three lines and ran past the slot on 40–42mm watches, so each part gets its
      // own line: the hour as the heading, then the date, then 節氣 and the day's god.
      VStack(alignment: .leading, spacing: 0) {
        Text(shichen?.dizhi.localizedHourName(in: displayLanguage) ?? "")
          .font(.headline)
          .widgetAccentable()
        Text(date.compactLunarDate(language: displayLanguage))
        let details = [date.nextJieJiWithinOneDay, date.twelveGod().map { $0.localizedName(in: displayLanguage) }]
          .compactMap { $0 }
          .joined(separator: " · ")
        if !details.isEmpty {
          Text(details)
            .foregroundStyle(.secondary)
        }
      }
      .font(.body)
      .lineLimit(1)
      .minimumScaleFactor(0.6)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

#Preview {
  RetangularWidgetView(date: .now)
}
