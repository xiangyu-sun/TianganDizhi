//
//  JIeqiListView.swift
//  TianganDizhi
//
//  Created by 孙翔宇 on 10/8/21.
//  Copyright © 2021 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - JieqiBrowseMode

/// How the 二十四節氣 screen lays the terms out.
enum JieqiBrowseMode: String {
  /// Season-grouped illustrations (iOS and macOS).
  case grid
  /// One text row per term (the only mode on watchOS).
  case list
}

// MARK: - JieqiListView

/// 二十四節氣: a gallery of the terms (or a plain list) in traditional order, 立春 first,
/// with the current term highlighted. A tap opens the term's page.
struct JieqiListView: View {
  @StateObject private var model = JieqiYearModel()
  @Environment(\.displayLanguage) private var displayLanguage
  #if !os(watchOS)
  @AppStorage(Constants.jieqiBrowseMode, store: Constants.sharedUserDefault) private var browseMode = JieqiBrowseMode.grid
  #endif

  var body: some View {
    content
      .navigationTitle("二十四節氣")
      .refreshingJieqiYear(model)
      #if os(iOS) || os(macOS)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          // One button that switches to the other layout. A segmented `Picker` sizes itself
          // from its content and was seen laid out too narrow until tapped; an icon button
          // has a fixed width.
          Button {
            browseMode = browseMode == .grid ? .list : .grid
          } label: {
            switch browseMode {
            case .grid: Label("列表", systemImage: "list.bullet")
            case .list: Label("圖庫", systemImage: "square.grid.2x2")
            }
          }
          .labelStyle(.iconOnly)
        }
        ShareCardToolbarItem(card: shareCard, language: displayLanguage)
      }
      #endif
  }

  // MARK: Private

  @ViewBuilder
  private var content: some View {
    #if os(watchOS)
    listContent
    #else
    switch browseMode {
    case .grid: JieqiGalleryView(model: model)
    case .list: listContent
    }
    #endif
  }

  private var listContent: some View {
    ScrollViewReader { proxy in
      List {
        // The seasonal-health notes below exist only in Chinese.
        if !displayLanguage.isChinese {
          ChineseOnlyCaption()
            .listRowInsets(EdgeInsets())
        }
        ForEach(Jieqi.traditionallyOrderedCases, id: \.self) { jieqi in
          NavigationLink(value: KnowledgeRoute.jieqiDetail(jieqi)) {
            JieqiCell(
              jieqi: jieqi,
              isCurrent: jieqi == model.current,
              daysUntil: model.daysUntil(jieqi),
              dayText: model.day(of: jieqi).map { JieqiYear.dayText($0, language: displayLanguage) })
          }
          .id(jieqi)
        }
      }
      .onAppear {
        if let current = model.current {
          proxy.scrollTo(current, anchor: .center)
        }
      }
    }
  }

  #if os(iOS) || os(macOS)
  /// The term the 時辰 tab shows (`displayedJieqi`): the one that began today, or the next
  /// to come. It can differ from the row the list highlights, which is the term in effect.
  private var shareCard: ShareCard? {
    let now = model.now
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
  NavigationStack {
    JieqiListView()
  }
}
