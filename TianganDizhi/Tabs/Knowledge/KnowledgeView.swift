//
//  KnowledgeView.swift
//  TianganDizhi
//
//  Created by 孙翔宇 on 04/09/2020.
//  Copyright © 2020 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - KnowledgeView

struct KnowledgeView: View {
  @Environment(\.bodyFont) var bodyFont
  @EnvironmentObject var router: AppRouter
  @State private var navigationPath = NavigationPath()

  var body: some View {
    NavigationStack(path: $navigationPath) {
      List {
        Section(header: Text("五行")) {
          NavigationLink(value: KnowledgeRoute.wuxing) {
            Text("五行以及衍生")
          }
          NavigationLink(value: KnowledgeRoute.wuyin) {
            Text("五音")
          }
        }
        Section(header: Text("十天干")) {
          NavigationLink(value: KnowledgeRoute.tianganList) {
            Text("十天干")
          }
        }
        Section(header: Text("十二地支")) {
          NavigationLink(value: KnowledgeRoute.dizhiDetail) {
            Text("十二地支")
          }
          NavigationLink(value: KnowledgeRoute.shici) {
            Text("十二時辰頌")
          }
          NavigationLink(value: KnowledgeRoute.twelveGods) {
            Text("十二建除神")
          }
        }
        Section {
          NavigationLink(value: KnowledgeRoute.jieqiList) {
            Text("二十四節氣")
          }
        }
        Section(header: Text("推算")) {
          NavigationLink(value: KnowledgeRoute.bazi) {
            Text("四柱八字推算")
          }
          NavigationLink(value: KnowledgeRoute.upcomingFestivals) {
            Text("節日曆")
          }
        }
        Section(header: Text("參考")) {
          NavigationLink(value: KnowledgeRoute.nayin) {
            Text("六十納音")
          }
        }
      }
      .font(bodyFont)
      .navigationTitle(Text("天干地支五行"))
      .navigationDestination(for: KnowledgeRoute.self) { route in
        Group {
          switch route {
          case .wuxing:
            WuxingRelationshipView()
          case .wuyin:
            WuyinView()
          case .tianganList:
            TianganListView()
          case .dizhiDetail:
            DizhiDetailView()
          case .dizhiRelationship(let dizhi):
            DizhiRelationshipView(dizhi: dizhi)
          case .shici:
            ShiciView()
          case .twelveGods:
            TwelveGodsListView()
          case .jieqiList:
            JieqiListView()
          case .jieqiDetail(let jieqi):
            JieqiDetailView(jieqi: jieqi)
          case .nayin:
            NayinListView()
          case .upcomingFestivals:
            UpcomingFestivalsView()
          case .customHolidays:
            CustomHolidaysView()
          case .bazi:
            BaziView()
          }
        }
      }
    }
    // Both hooks: `onAppear` covers the tab being built by the widget tap
    // itself, `onChange` covers a tap while the tab is already alive.
    .onAppear(perform: openPendingRoute)
    .onChange(of: router.pendingKnowledgeRoutes) { _, _ in
      openPendingRoute()
    }
  }

  /// Replaces the stack with the screens a widget tap asked for (a list, then the
  /// term pushed on it).
  private func openPendingRoute() {
    let routes = router.pendingKnowledgeRoutes
    guard !routes.isEmpty else { return }
    router.pendingKnowledgeRoutes = []
    navigationPath = NavigationPath(routes)
  }
}

#Preview {
  KnowledgeView()
    .environmentObject(AppRouter())
}
