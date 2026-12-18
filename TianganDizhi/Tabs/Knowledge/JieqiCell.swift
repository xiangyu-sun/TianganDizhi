//
//  JieqiCell.swift
//  TianganDizhi
//
//  Created by 孙翔宇 on 10/8/21.
//  Copyright © 2021 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - JieqiCell

struct JieqiCell: View {
  @Environment(\.bodyFont) var bodyFont
  @Environment(\.title3Font) var title3Font
  @Environment(\.displayLanguage) var displayLanguage

  let jieqi: Jieqi
  var isCurrent: Bool = false
  var daysUntil: Int? = nil
  /// The term's start day as text ("12月21日"), when known.
  var dayText: String? = nil

  var body: some View {
    #if os(watchOS)
    VStack(alignment: .leading) {
      jieqiHeader
      Text(jieqi.qishierHou.converted(to: displayLanguage))
        .font(bodyFont)
      Text(jieqi.healthTip.converted(to: displayLanguage))
        .font(bodyFont)
      Text(jieqi.seasonalFoods.converted(to: displayLanguage))
        .font(bodyFont)

      Image(uiImage: jieqi.image)
        .resizable()
        .aspectRatio(contentMode: .fit)
        .accessibilityHidden(true)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilityText)

    #else
    HStack {
      VStack(alignment: .leading) {
        jieqiHeader
        Text(jieqi.qishierHou.converted(to: displayLanguage))
          .font(bodyFont)
        Text(jieqi.healthTip.converted(to: displayLanguage))
          .font(bodyFont)
        Text(jieqi.seasonalFoods.converted(to: displayLanguage))
          .font(bodyFont)
      }
      // A fixed square: the art is 1:1 and should not shrink with the text beside it.
      Image(jieqi.imageName)
        .resizable()
        .scaledToFill()
        .frame(width: 72, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .accessibilityHidden(true)
        .accessibilityIgnoresInvertColors()
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilityText)
    .listRowBackground(isCurrent ? Color.accentColor.opacity(0.12) : Color.clear)
    #endif
  }

  /// Name, 節/氣 and 七十二候; outside Chinese the name is followed by its English
  /// gloss and the (Chinese-only) 節/氣 marker is dropped.
  private var accessibilityText: String {
    let day = dayText.map { displayLanguage.isChinese ? "，\($0)" : ", \($0)" } ?? ""
    if displayLanguage.isChinese {
      return "\(jieqi.localizedName(in: displayLanguage))，\((jieqi.qi ? "氣" : "節").converted(to: displayLanguage))\(day)，\(jieqi.qishierHou.converted(to: displayLanguage))"
    }
    return GlossedText.accessibilityText(glyph: jieqi.localizedName(in: displayLanguage.glyphLanguage), gloss: jieqi.localizedName(in: displayLanguage)) + day + ", " + jieqi.qishierHou
  }

  private var jieqiHeader: some View {
    HStack {
      HStack {
        GlossedText(glyph: jieqi.localizedName(in: displayLanguage.glyphLanguage), gloss: displayLanguage.isChinese ? "" : jieqi.localizedName(in: displayLanguage))
        if displayLanguage.isChinese {
          Text("(\((jieqi.qi ? "氣" : "節").converted(to: displayLanguage)))")
        }
      }
      .font(title3Font)

      if let dayText {
        Text(verbatim: dayText)
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      if isCurrent {
        Text("當前")
          .font(.caption.bold())
          .onAccentForeground()
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(Color.accentColor, in: .capsule)
      } else if let days = daysUntil {
        Text("\(days)日後")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
  }
}

#Preview {
  JieqiCell(jieqi: .whiteDew, isCurrent: true)
}

// MARK: - On-accent foreground

/// Text colour for a fill drawn in the accent colour. The app's accent colour is the system
/// label colour (near black in light mode, white in dark mode), so a fixed white label was
/// invisible on the dark-mode fill; this takes the opposite colour.
private struct OnAccentForeground: ViewModifier {
  @Environment(\.colorScheme) private var colorScheme

  func body(content: Content) -> some View {
    content.foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
  }
}

extension View {
  /// Foreground for text on a `Color.accentColor` background.
  func onAccentForeground() -> some View {
    modifier(OnAccentForeground())
  }
}
