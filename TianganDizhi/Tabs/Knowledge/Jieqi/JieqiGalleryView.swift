//
//  JieqiGalleryView.swift
//  TianganDizhi
//
//  The 24 solar terms as a gallery of their illustrations, grouped by season.
//  iOS and macOS only: the watch uses the list.
//

#if !os(watchOS)
import ChineseAstrologyCalendar
import SwiftUI

// MARK: - JieqiGalleryView

struct JieqiGalleryView: View {

  @ObservedObject var model: JieqiYearModel

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView {
        if !displayLanguage.isChinese {
          // The seasonal-health notes on the detail pages exist only in Chinese.
          ChineseOnlyCaption()
        }
        // One grid for all four seasons, so every card is a direct child the proxy can
        // scroll to (nested lazy grids hide their cards' ids until they are drawn).
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 240), spacing: 12, alignment: .top)], spacing: 12, pinnedViews: .sectionHeaders) {
          ForEach(Season.allCases, id: \.self) { season in
            Section {
              ForEach(terms(in: season), id: \.self) { jieqi in
                NavigationLink(value: KnowledgeRoute.jieqiDetail(jieqi)) {
                  JieqiGalleryCard(
                    jieqi: jieqi,
                    dayText: model.day(of: jieqi).map { JieqiYear.dayText($0, language: displayLanguage) },
                    isCurrent: jieqi == model.current,
                    daysUntil: model.daysUntil(jieqi))
                }
                .buttonStyle(.plain)
                .id(jieqi)
              }
            } header: {
              header(season)
            }
          }
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
      }
      .onAppear { scrollToCurrent(proxy) }
    }
    .background { TexturedBackground() }
  }

  // MARK: Private

  @Environment(\.displayLanguage) private var displayLanguage
  @Environment(\.title3Font) private var title3Font

  private func terms(in season: Season) -> [Jieqi] {
    Jieqi.traditionallyOrderedCases.filter { $0.season == season }
  }

  private func header(_ season: Season) -> some View {
    Text(season.localizedName(in: displayLanguage))
      .font(title3Font)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal)
      .padding(.vertical, 6)
      .background(.bar)
      // Full width, past the grid's own side padding.
      .padding(.horizontal, -16)
      .accessibilityAddTraits(.isHeader)
  }

  private func scrollToCurrent(_ proxy: ScrollViewProxy) {
    guard let current = model.current else { return }
    // The lazy grid needs a pass to know where the card is.
    DispatchQueue.main.async {
      proxy.scrollTo(current, anchor: .center)
    }
  }
}

// MARK: - JieqiGalleryCard

/// One term: its illustration over an ink-on-paper caption band, so the text never
/// sits on the pale kraft of the art.
struct JieqiGalleryCard: View {

  let jieqi: Jieqi
  let dayText: String?
  var isCurrent = false
  var daysUntil: Int?

  var body: some View {
    VStack(spacing: 0) {
      // A square frame first, so the art fills it whatever width the grid gives.
      Color.clear
        .aspectRatio(1, contentMode: .fit)
        .overlay {
          Image(jieqi.imageName)
            .resizable()
            .scaledToFill()
            .accessibilityHidden(true)
            .accessibilityIgnoresInvertColors()
        }
        .clipped()
      caption
    }
    .background(paper)
    .clipShape(RoundedRectangle(cornerRadius: 10))
    .overlay {
      RoundedRectangle(cornerRadius: 10)
        .stroke(isCurrent ? Color.accentColor : Color.primary.opacity(0.18), lineWidth: isCurrent ? 2 : 1)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilityText)
  }

  // MARK: Private

  @Environment(\.displayLanguage) private var displayLanguage
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.bodyFont) private var bodyFont
  @Environment(\.footnote) private var footnote

  private var paper: Color {
    colorScheme == .dark ? Color(white: 0.16) : Color(red: 0.96, green: 0.92, blue: 0.84)
  }

  private var caption: some View {
    HStack(alignment: .top, spacing: 4) {
      VStack(alignment: .leading, spacing: 2) {
        GlossedText(
          glyph: jieqi.localizedName(in: displayLanguage.glyphLanguage),
          gloss: displayLanguage.isChinese ? "" : jieqi.localizedName(in: displayLanguage),
          glossLines: 2)
          .font(bodyFont)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
        if let dayText {
          Text(verbatim: dayText)
            .font(footnote)
            .foregroundStyle(.secondary)
        }
      }
      Spacer(minLength: 0)
      if isCurrent {
        Text("當前")
          .font(.caption.bold())
          .foregroundStyle(.white)
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(Color.accentColor, in: .capsule)
      } else if let daysUntil {
        Text("\(daysUntil)日後")
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      }
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  /// The name (with 節/氣 in Chinese), the start day, and whether it is current or next.
  private var accessibilityText: String {
    var parts: [String] = []
    if displayLanguage.isChinese {
      parts.append(jieqi.localizedName(in: displayLanguage) + (jieqi.qi ? "氣" : "節").converted(to: displayLanguage))
    } else {
      parts.append(GlossedText.accessibilityText(glyph: jieqi.localizedName(in: displayLanguage.glyphLanguage), gloss: jieqi.localizedName(in: displayLanguage)))
    }
    if let dayText { parts.append(dayText) }
    let bundle = displayLanguage.localizationBundle
    if isCurrent {
      parts.append(String(localized: "當前", bundle: bundle))
    } else if let daysUntil {
      parts.append(daysUntil.daysUntilText(language: displayLanguage))
    }
    return parts.joined(separator: ", ")
  }
}
#endif
