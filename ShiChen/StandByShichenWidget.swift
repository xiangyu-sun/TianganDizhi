import ChineseAstrologyCalendar
import Intents
import SwiftUI
import WidgetKit

/// A clear, glanceable current-hour companion for the iPhone StandBy widget pair.
struct StandByShichenWidget: Widget {
  let kind = "StandByShichen"

  var body: some WidgetConfiguration {
    IntentConfiguration(
      kind: kind,
      intent: ConfigurationIntent.self,
      provider: ShichenTimelineProvider()) { entry in
      StandByShichenWidgetView(date: entry.date)
        .widgetDeepLink(kind: kind)
    }
    .configurationDisplayName(WidgetConstants.standByWidgetTitle)
    .description(WidgetConstants.standByWidgetDescription)
    .supportedFamilies([.systemSmall])
  }
}

private struct StandByShichenWidgetView: View {
  @Environment(\.displayLanguage) private var displayLanguage

  var date: Date

  var body: some View {
    if let shichen = date.shichen {
      VStack(spacing: 0) {
        Text(date.compactLunarDate(language: displayLanguage))
          .font(.system(.caption, design: .rounded).weight(.medium))
          .foregroundStyle(.secondary)
          .lineLimit(displayLanguage.isChinese ? 1 : 2)
          .minimumScaleFactor(0.7)
          .multilineTextAlignment(.center)
          .frame(maxWidth: .infinity)

        Spacer(minLength: 4)

        Text(shichen.dizhi.chineseCharacter.converted(to: displayLanguage))
          .font(.system(size: 58, weight: .regular, design: .serif))
          .accessibilityHidden(true)

        Text(shichen.dizhi.localizedHourName(in: displayLanguage))
          .font(.system(.headline, design: .rounded).weight(.semibold))
          .lineLimit(1)
          .minimumScaleFactor(0.7)

        Spacer(minLength: 4)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .containerBackground(for: .widget) { Color.clear }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(
        Text(verbatim: "\(date.compactLunarDate(language: displayLanguage)), \(shichen.dizhi.localizedHourName(in: displayLanguage))")
      )
    } else {
      Color.clear
        .containerBackground(for: .widget) { Color.clear }
    }
  }
}
