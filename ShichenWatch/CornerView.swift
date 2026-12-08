//
//  CornerView.swift
//  ShichenWatch Watch App
//
//  Created by Xiangyu Sun on 24/6/22.
//  Copyright © 2022 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI
import WidgetKit

// MARK: - CornerView

struct CornerView: View {
  let date: Date

  var body: some View {
    ZStack {
      Text(date.lunarDayText)
        .font(.largeTitle)
        // The corner slot is about 40pt wide: 三十 or "30th" at full size was cut to "…".
        .lineLimit(1)
        .minimumScaleFactor(0.4)
    }
    .widgetLabel {
      if let shichen = date.shichen {
        let start = date.timeIntervalSince1970 - shichen.startDate.timeIntervalSince1970

        let base = shichen.endDate.timeIntervalSince1970 - shichen.startDate.timeIntervalSince1970
        Gauge(value: start / base) { } currentValueLabel: { } minimumValueLabel: {
          Text(shichen.dizhi.chineseCharacter)
            .foregroundStyle(.primary)
        } maximumValueLabel: {
          Text(shichen.dizhi.next.chineseCharacter)
            .foregroundStyle(.secondary)
        }
      }
    }
    .widgetAccentable()
  }
}

#Preview {
  CornerView(date: .now)
}
