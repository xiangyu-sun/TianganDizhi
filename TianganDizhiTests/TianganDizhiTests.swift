//
//  TianganDizhiTests.swift
//  TianganDizhiTests
//
//  Created by 孙翔宇 on 25/03/2020.
//  Copyright © 2020 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import Foundation
import Testing
@testable import TianganDizhi
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ShichenTimeLineSchedulerTests {

  @Test("Timeline contains the current date plus 12 hourly entries")
  func timelineCount() {
    let timeline = ShichenTimeLineSceduler.buildTimeLine()
    // buildTimeLine() emits an entry for "now" followed by one entry per hour
    // covering all 12 shichen boundaries, so 1 + 12 = 13.
    #expect(timeline.count == 13)
  }

  @Test("Timeline entries have normalized time components at hour boundaries")
  func timelineEntriesNormalized() {
    let timeline = ShichenTimeLineSceduler.buildTimeLine()
    let comp: Set<Calendar.Component> = [.hour, .minute, .second, .nanosecond]

    let second = timeline[1]
    let third = timeline[2]
    let secondDP = Calendar.current.dateComponents(comp, from: second)
    let thirdDP = Calendar.current.dateComponents(comp, from: third)

    #expect(secondDP.minute == 0)
    #expect(secondDP.second == 0)
    #expect(secondDP.nanosecond == 0)

    #expect(thirdDP.minute == 0)
    #expect(thirdDP.second == 0)
    #expect(thirdDP.nanosecond == 0)
  }

  @Test("Timeline entries are spaced exactly 1 hour apart")
  func timelineHourlySpacing() {
    let timeline = ShichenTimeLineSceduler.buildTimeLine()
    let comp: Set<Calendar.Component> = [.hour, .minute, .second, .nanosecond]

    let third = timeline[2]
    let forth = timeline[3]
    let fivth = timeline[4]

    let thirdToForth = Calendar.current.dateComponents(comp, from: third, to: forth)
    #expect(thirdToForth.hour == 1)
    #expect(thirdToForth.minute == 0)
    #expect(thirdToForth.second == 0)

    let forthToFivth = Calendar.current.dateComponents(comp, from: forth, to: fivth)
    #expect(forthToFivth.hour == 1)
    #expect(forthToFivth.minute == 0)
    #expect(forthToFivth.second == 0)
  }
}

/// The bundled illustrations (12 建除, 24 節氣) are looked up by name; a regenerated or
/// re-encoded set must not silently lose one. Checks the app bundle the tests run in.
struct BundledArtworkTests {

  @Test("Every 建除 god has its illustration in the app bundle", arguments: TwelveGods.allCases)
  func twelveGodArtworkExists(_ god: TwelveGods) {
    #expect(Self.hasImage(named: god.pinYinWithoutAccent), "missing 建除 art: \(god.pinYinWithoutAccent)")
  }

  @Test("Every 節氣 has its illustration in the app bundle", arguments: Jieqi.allCases)
  func jieqiArtworkExists(_ jieqi: Jieqi) {
    #expect(Self.hasImage(named: jieqi.imageName), "missing 節氣 art: \(jieqi.imageName)")
  }

  private static func hasImage(named name: String) -> Bool {
    #if canImport(UIKit)
    UIImage(named: name) != nil
    #else
    NSImage(named: name) != nil
    #endif
  }
}
