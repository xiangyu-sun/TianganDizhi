import ChineseAstrologyCalendar
import SwiftUI
import JingluoShuxue

// MARK: - WatchStackView

struct WatchStackView: View {
  @Environment(\.displayLanguage) private var displayLanguage
  let date: Date

  @AppStorage(Constants.springFestiveForegroundEnabled, store: Constants.sharedUserDefault)
  var springFestiveForegroundEnabled = false
  @AppStorage(Constants.springFestiveBackgroundEnabled, store: Constants.sharedUserDefault)
  var springFestiveBackgroundEnabled = false

  @AppStorage(Constants.useTranditionalNaming, store: Constants.sharedUserDefault)
  var useTranditionalNaming = false

  var body: some View {
    VStack(spacing: 2) {
      if displayLanguage.isChinese {
        FullDateTitleView(date: date)
          .font(.footnote)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      } else {
        // The full English title ("10th Month 30th, Year of the Horse (Bǐngwǔ) Grasp")
        // only fit as two tiny lines; the short date keeps one readable line.
        Text(englishTitle)
          .font(.footnote)
          .lineLimit(1)
          .minimumScaleFactor(0.6)
      }
      if let shichen = date.shichen {
        HStack(spacing: 6) {
          column(shichen.dizhi.previous)
            .foregroundStyle(Color.secondary)
          column(shichen.dizhi, isCurrent: true)
          column(shichen.dizhi.next)
            .foregroundStyle(Color.secondary)
        }
      }
    }
    .widgetAccentable()
    .foregroundStyle(springFestiveForegroundEnabled ? Color("springfestivaltext") : Color.primary)
    .containerBackground(for: .widget) {
      Color.black
    }
  }

  private var englishTitle: String {
    date.compactLunarDate(language: displayLanguage)
      + (date.nextJieJiWithinOneDay.map { " · " + $0 } ?? "")
  }

  /// Three columns share the width equally, so a long name shrinks inside its own
  /// column instead of wrapping (黃/昏 stacked vertically on 40mm) or pushing the
  /// neighbours off the edge.
  private func column(_ dizhi: Dizhi, isCurrent: Bool = false) -> some View {
    VStack(spacing: 0) {
      Text("\(dizhi.localizedHourName(in: displayLanguage.glyphLanguage))")
        .font(.footnote)
        .scaleEffect(isCurrent ? 1.1 : 1)
      ShichenWatchInformationView(shichen: dizhi)
    }
    .frame(maxWidth: .infinity)
  }
}

// MARK: - ShichenWatchInformationView

struct ShichenWatchInformationView: View {
  @Environment(\.displayLanguage) private var displayLanguage

  let shichen: Dizhi
  var body: some View {
    Group {
      if displayLanguage.isChinese {
        HStack(spacing: 2) {
          Text(shichen.aliasName.converted(to: displayLanguage))
          Text(shichen.luizhu.organText(in: displayLanguage))
        }
      } else {
        // The 時辰 glyph above already names the hour; the Chinese alias (黃昏) was a
        // third row that squeezed the English organ name down to an unreadable size.
        // "Triple Burner" is wider than a third of the widget even when shrunk, so it
        // may take a second line instead of being cut off.
        Text(shichen.luizhu.organText(in: displayLanguage))
          .lineLimit(2)
          .multilineTextAlignment(.center)
          .allowsTightening(true)
      }
    }
    .lineLimit(1)
    .minimumScaleFactor(0.6)
    .widgetAccentable()
    .font(.footnote)
  }

}
