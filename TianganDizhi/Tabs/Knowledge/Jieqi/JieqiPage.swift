//
//  JieqiPage.swift
//  TianganDizhi
//
//  One solar term's page: illustration, start day, 節/氣, 月建, 黃經, the three 候,
//  the health tip and seasonal foods. Compiled into the app and the watch app, so
//  nothing here may use iOS/macOS-only API (sharing, key handling, scroll paging).
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - JieqiDetailView

/// The screen a term's route opens: a swipeable pager of all 24 terms on iOS and
/// macOS, the single page on watchOS.
struct JieqiDetailView: View {

  let jieqi: Jieqi

  var body: some View {
    #if os(watchOS)
    JieqiPage(model: model, jieqi: jieqi)
      .navigationTitle(Text(verbatim: jieqi.localizedName(in: displayLanguage)))
      .refreshingJieqiYear(model)
    #else
    JieqiPager(model: model, initial: jieqi)
      .refreshingJieqiYear(model)
    #endif
  }

  // MARK: Private

  @StateObject private var model = JieqiYearModel()
  @Environment(\.displayLanguage) private var displayLanguage
}

// MARK: - JieqiPage

struct JieqiPage: View {

  @ObservedObject var model: JieqiYearModel
  let jieqi: Jieqi

  var body: some View {
    ScrollView {
      #if os(watchOS)
      details
      #else
      ViewThatFits(in: .horizontal) {
        // Wide windows (iPad, Mac): the art beside the text.
        HStack(alignment: .top, spacing: 24) {
          hero
            .frame(maxWidth: 420)
          details
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 720)
        VStack(spacing: 16) {
          hero
          details
        }
      }
      .padding()
      #endif
    }
    #if os(watchOS)
    .containerBackground(for: .navigation) {
      Image(uiImage: jieqi.image)
        .resizable()
        .scaledToFill()
        .overlay(Color.black.opacity(0.62))
    }
    #endif
  }

  // MARK: Private

  @Environment(\.displayLanguage) private var displayLanguage
  @Environment(\.titleFont) private var titleFont
  @Environment(\.bodyFont) private var bodyFont
  @Environment(\.footnote) private var footnote

  private var isCurrent: Bool { model.current == jieqi }

  private var dayText: String? {
    model.day(of: jieqi).map { JieqiYear.dayText($0, language: displayLanguage) }
  }

  #if !os(watchOS)
  private var hero: some View {
    Image(jieqi.imageName)
      .resizable()
      .scaledToFit()
      .clipShape(RoundedRectangle(cornerRadius: 10))
      .overlay {
        RoundedRectangle(cornerRadius: 10)
          .stroke(Color.primary.opacity(0.2), lineWidth: 1)
      }
      .frame(maxWidth: 560)
      .accessibilityHidden(true)
      .accessibilityIgnoresInvertColors()
  }
  #endif

  private var details: some View {
    VStack(alignment: .leading, spacing: 14) {
      header
      facts
      if !displayLanguage.isChinese {
        // 七十二候, the health tip and the foods exist only in Chinese.
        ChineseOnlyCaption()
          .padding(.horizontal, -16)
      }
      pentads
      section("健康提示", text: jieqi.healthTip)
      section("時令食物", text: jieqi.seasonalFoods)
    }
    .font(bodyFont)
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        GlossedText(
          glyph: jieqi.localizedName(in: displayLanguage.glyphLanguage),
          gloss: displayLanguage.isChinese ? "" : jieqi.localizedName(in: displayLanguage))
          .font(titleFont)
        if displayLanguage.isChinese {
          Text("(\((jieqi.qi ? "氣" : "節").converted(to: displayLanguage)))")
        }
      }
      HStack(spacing: 8) {
        if let dayText {
          Text(verbatim: dayText)
            .foregroundStyle(.secondary)
        }
        if isCurrent {
          Text("當前")
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.accentColor, in: .capsule)
        } else if let days = model.daysUntil(jieqi) {
          Text("\(days)日後")
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  private var facts: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12, alignment: .topLeading)], alignment: .leading, spacing: 8) {
      fact(Text("月建"), value: jieqi.monthBranch.localizedName(in: displayLanguage.glyphLanguage))
      fact(Text("黃經"), value: "\(jieqi.celestialLongitude)°")
      fact(Text("次序"), value: "\(jieqi.traditionalOrder)/24")
    }
  }

  private func fact(_ label: Text, value: String) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      label
        .font(footnote)
        .foregroundStyle(.secondary)
      Text(verbatim: value)
    }
    .accessibilityElement(children: .combine)
  }

  /// The three 候, the one under way marked.
  private var pentads: some View {
    let active = JieqiYear.activePentadIndex(for: jieqi, now: model.now)
    return VStack(alignment: .leading, spacing: 6) {
      ForEach(Array(jieqi.pentads.enumerated()), id: \.offset) { index, text in
        HStack(alignment: .firstTextBaseline, spacing: 10) {
          pentadLabel(index)
            .font(footnote.bold())
            .foregroundStyle(active == index ? Color.accentColor : Color.secondary)
            .frame(minWidth: 40, alignment: .leading)
          Text(text.converted(to: displayLanguage))
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(active == index ? Color.accentColor.opacity(0.12) : Color.clear, in: .rect(cornerRadius: 6))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(active == index ? .isSelected : [])
      }
    }
  }

  private func pentadLabel(_ index: Int) -> Text {
    switch index {
    case 0: Text("初候")
    case 1: Text("二候")
    default: Text("三候")
    }
  }

  private func section(_ title: LocalizedStringKey, text: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(title)
        .font(footnote)
        .foregroundStyle(.secondary)
      Text(text.converted(to: displayLanguage))
    }
  }
}
