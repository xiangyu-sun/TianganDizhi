//
//  AppRouter.swift
//  TianganDizhi
//
//  Created by Xiangyu Sun on 04/09/26.
//  Copyright © 2026 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - AppTab

/// The five root tabs. Raw values are stable identifiers, not display strings.
enum AppTab: String, Hashable, CaseIterable {
  case shichen
  case knowledge
  case gua
  case chart
  case settings
}

// MARK: - AppRouter

/// Owns root-level tab selection so a widget deep link can steer the UI from the
/// `App` scene, above `ContentView`.
final class AppRouter: ObservableObject {

  @Published var selectedTab = AppTab.shichen

  /// The screens inside 天干地支 that a widget tap (or a link from another tab)
  /// should open, outermost first. `KnowledgeView` consumes them (and resets them
  /// to empty) so the tap lands on the content the widget shows rather than on the
  /// tab's root list.
  @Published var pendingKnowledgeRoutes: [KnowledgeRoute] = []

  /// The single screen to open: the first of ``pendingKnowledgeRoutes``. Setting it
  /// replaces the whole path with that one screen (or clears it).
  var pendingKnowledgeRoute: KnowledgeRoute? {
    get { pendingKnowledgeRoutes.first }
    set { pendingKnowledgeRoutes = newValue.map { [$0] } ?? [] }
  }

  /// The 天干地支 screen matching a widget, or `nil` when the tab root is the
  /// right landing spot.
  static func knowledgeRoute(forWidgetKind kind: String) -> KnowledgeRoute? {
    switch kind {
    case "Jieqi", "JieqiHealth", "com.uriphium.tinagandizhi.countdown.widget":
      .jieqiList
    case "SpecialDay":
      .upcomingFestivals
    // 今日宜忌 is driven by the day's 建除神.
    case "LuckWidget":
      .twelveGods
    default:
      nil
    }
  }

  /// The screens a widget tap opens: ``knowledgeRoute(forWidgetKind:)`` and, for a
  /// 節氣 widget whose link names a term, that term's page on top of the list.
  static func knowledgeRoutes(forWidgetKind kind: String, term: Jieqi? = nil) -> [KnowledgeRoute] {
    guard let route = knowledgeRoute(forWidgetKind: kind) else { return [] }
    if route == .jieqiList, let term {
      return [.jieqiList, .jieqiDetail(term)]
    }
    return [route]
  }

  /// Where a tap on each widget lands. Widgets about the current time and date go
  /// to 時辰; the seasonal and almanac ones go to 天干地支, where that content lives.
  static func destination(forWidgetKind kind: String) -> AppTab {
    switch kind {
    case "ShiChen", "ShiChenByMinute", "Nongli", "CalendarWidget", "ShiChenStack":
      .shichen
    // The kind string has a shipped typo ("tinagandizhi") that can't be
    // renamed without orphaning already-placed widgets, but the countdown
    // it displays is a 節氣 countdown — that content lives in 天干地支
    // (.knowledge), not 時辰.
    case "Jieqi", "JieqiHealth", "SpecialDay", "LuckWidget", "com.uriphium.tinagandizhi.countdown.widget":
      .knowledge
    default:
      .shichen
    }
  }
}
