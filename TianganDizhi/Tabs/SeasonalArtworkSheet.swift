//
//  SeasonalArtworkSheet.swift
//  TianganDizhi
//
//  The 時辰 screen's way into the 節氣 and 建除 art: a tap on the day's 建除 god or on
//  the 節氣 line opens its picture here, with a share button and a link to the full
//  list in 天干地支.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - SeasonalArtwork

/// The picture a tap on the 時辰 screen opens.
enum SeasonalArtwork: Identifiable, Hashable {
  /// A solar term, `daysUntil` days from the day shown (0 on its own day).
  case jieqi(Jieqi, startDate: Date, daysUntil: Int)
  /// A 建除 god.
  case twelveGod(TwelveGods)

  var id: Self { self }

  /// The 節氣 the 時辰 screen's 節氣 line names on `date`.
  static func jieqi(on date: Date) -> SeasonalArtwork? {
    guard let occurrence = date.displayedJieqi else { return nil }
    return .jieqi(occurrence.jieqi, startDate: occurrence.startDate, daysUntil: max(0, occurrence.days(from: date, calendar: .solarTerm)))
  }

  var imageName: String {
    switch self {
    case .jieqi(let jieqi, _, _): jieqi.imageName
    case .twelveGod(let god): god.pinYinWithoutAccent
    }
  }

  /// The share card for this picture on `date`.
  func card(on date: Date, language: DisplayLanguage) -> ShareCard {
    switch self {
    case .jieqi(let jieqi, let startDate, let daysUntil):
      .specialDay(.make(jieqi: jieqi, startDate: startDate, daysUntil: daysUntil, language: language))
    case .twelveGod(let god):
      .twelveGod(.make(god: god, date: date, language: language))
    }
  }

  /// The screen in 天干地支 that lists all of its kind.
  var knowledgeRoute: KnowledgeRoute {
    switch self {
    case .jieqi: .jieqiList
    case .twelveGod: .twelveGods
    }
  }

  /// The screens to open: the term's page on top of the 節氣 list, or the list of all
  /// 建除 gods.
  var knowledgeRoutes: [KnowledgeRoute] {
    switch self {
    case .jieqi(let jieqi, _, _): [.jieqiList, .jieqiDetail(jieqi)]
    case .twelveGod: [.twelveGods]
    }
  }
}

// MARK: - SeasonalArtworkSheet

struct SeasonalArtworkSheet: View {
  let artwork: SeasonalArtwork
  let date: Date

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 16) {
          Image(artwork.imageName)
            .resizable()
            .scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 8))
            // Short enough that the text and share button start on the first screen.
            .frame(maxWidth: 420, maxHeight: 380)
            .accessibilityHidden(true)

          details
            .frame(maxWidth: 420, alignment: .leading)

          ShareCardLink(card: artwork.card(on: date, language: displayLanguage), language: displayLanguage)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

          Button {
            router.pendingKnowledgeRoutes = artwork.knowledgeRoutes
            router.selectedTab = .knowledge
            dismiss()
          } label: {
            Label {
              switch artwork {
              case .jieqi: Text("二十四節氣")
              case .twelveGod: Text("十二建除神")
              }
            } icon: {
              Image(systemName: "square.grid.2x2")
            }
          }
          .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity)
      }
      .font(bodyFont)
      .navigationTitle(Text(verbatim: title))
      #if os(iOS)
      .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button {
            dismiss()
          } label: {
            Text("完成")
          }
        }
      }
    }
    #if os(macOS)
    .frame(minWidth: 460, minHeight: 680)
    #endif
  }

  // MARK: Private

  @EnvironmentObject private var router: AppRouter
  @Environment(\.dismiss) private var dismiss
  @Environment(\.displayLanguage) private var displayLanguage
  @Environment(\.bodyFont) private var bodyFont
  @Environment(\.titleFont) private var titleFont

  private var title: String {
    switch artwork {
    case .jieqi(let jieqi, _, _): jieqi.localizedName(in: displayLanguage)
    case .twelveGod(let god): god.localizedName(in: displayLanguage)
    }
  }

  @ViewBuilder
  private var details: some View {
    switch artwork {
    case .jieqi(let jieqi, _, let daysUntil):
      VStack(alignment: .leading, spacing: 8) {
        HStack(alignment: .firstTextBaseline) {
          GlossedText(glyph: jieqi.localizedName(in: displayLanguage.glyphLanguage), gloss: displayLanguage.isChinese ? "" : jieqi.localizedName(in: displayLanguage))
            .font(titleFont)
          Spacer()
          Text(daysUntil.daysUntilText(language: displayLanguage))
            .foregroundStyle(.secondary)
        }
        if !displayLanguage.isChinese {
          ChineseOnlyCaption()
            .padding(.horizontal, -16)
        }
        // 七十二候 and the health tip are library prose, Chinese only.
        Text(jieqi.qishierHou.converted(to: displayLanguage))
          .foregroundStyle(.secondary)
        Text(jieqi.healthTip.converted(to: displayLanguage))
      }
    case .twelveGod(let god):
      VStack(alignment: .leading, spacing: 8) {
        HStack(alignment: .firstTextBaseline) {
          GlossedText(glyph: god.localizedName(in: displayLanguage.glyphLanguage), gloss: displayLanguage.isChinese ? "" : god.localizedName(in: displayLanguage))
            .font(titleFont)
          Spacer()
          if date.twelveGod() == god {
            Text("今日")
              .foregroundStyle(.secondary)
          }
        }
        if !displayLanguage.isChinese {
          ChineseOnlyCaption()
            .padding(.horizontal, -16)
        }
        Text(god.meaning.converted(to: displayLanguage))
        Text("宜：\(god.do.converted(to: displayLanguage))")
        Text("忌：\(god.dontDo.converted(to: displayLanguage))")
      }
    }
  }
}
