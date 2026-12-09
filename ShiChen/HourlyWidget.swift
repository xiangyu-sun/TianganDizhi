//
//  HourlyWidget.swift
//  TianganDizhi
//
//  Created by Xiangyu Sun on 20/4/25.
//  Copyright © 2025 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import Intents
import SwiftUI
import WidgetKit

// MARK: - HourlyWidget

struct HourlyWidget: Widget {
  let kind = "ShiChenByMinute"

  var supportedFamilies: [WidgetFamily] {
    [.accessoryCircular]
  }

  var body: some WidgetConfiguration {
    IntentConfiguration(kind: kind, intent: ConfigurationIntent.self, provider: MinuteTimelineProvider()) { entry in
      ShiChenEntryView(entry: entry)
        .widgetDeepLink(kind: kind)
    }
    .configurationDisplayName("十二時辰")
    .description("十二地支為名的十二時辰組件，更新頻率為十五分鐘。")
    .supportedFamilies(supportedFamilies)
  }
}
