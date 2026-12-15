//
//  WatchMainView.swift
//  TianganDizhi
//
//  Created by Xiangyu Sun on 20/2/23.
//  Copyright © 2023 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - WatchMainView

struct WatchMainView: View {
  @Environment(\.displayLanguage) private var displayLanguage
  let date: Date
  let wetherData: WeatherData.Information?
  @AppStorage(Constants.useTranditionalNaming, store: Constants.sharedUserDefault)
  var useTranditionalNaming = false
  @Environment(\.titleFont) var titleFont
  @Environment(\.footnote) var footnote

  var body: some View {
    Group {
      if displayLanguage.isChinese {
        chineseHeader
      } else {
        englishHeader
      }
      if let shichen = date.shichen {
        // The 地支 glyphs keep their size on the small watch dial, so the free middle
        // is only about 40% of its width; a wider centre ran into 卯, 酉 and the
        // diagonal glyphs.
        CircularContainerView(currentShichen: shichen.dizhi, padding: -24, centreRatio: 0.42) {
          VStack(spacing: 0) {
            Text(shichen.dizhi.aliasName.converted(to: displayLanguage))
              .font(titleFont)
            if displayLanguage.isChinese {
              Text(shichen.dizhi.luizhu.organText(in: displayLanguage))
                .font(footnote)
            }
          }
        }
        // Below about 110pt the twelve fixed-size glyphs run into each other, so the
        // dial takes its height before the text lines around it.
        .layoutPriority(1)
        if !displayLanguage.isChinese {
          // English organ names ("Triple Burner") are far wider than the glyphs and
          // can't fit inside the ring at a readable size, so they sit under the dial.
          Text(shichen.dizhi.luizhu.organText(in: displayLanguage))
            .font(footnote)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        HStack(spacing: 5) {
          Text(shichen.dizhi.next.localizedHourName(in: displayLanguage.glyphLanguage))
          Text(date.nextShichenTime, style: .relative)
        }
          .font(footnote)
          .fontWeight(.medium)
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
          .padding(.horizontal, 4)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(date.nextShichenCountdown(language: displayLanguage))
          .accessibilityAddTraits(.updatesFrequently)
      }
    }
  }

  private var moonPhase: (symbol: String, name: String)? {
    if let value = wetherData {
      (value.moonPhase.moonPhase.symbolName, value.moonPhase.name(traditionnal: true, language: displayLanguage))
    } else if let moonPhase = date.chineseDay()?.moonPhase {
      (moonPhase.moonPhase.symbolName, moonPhase.name(traditionnal: useTranditionalNaming, language: displayLanguage))
    } else {
      nil
    }
  }

  private var chineseHeader: some View {
    HStack {
      Text(date.compactLunarDate(language: displayLanguage))
      if let moonPhase {
        Image(systemName: moonPhase.symbol)
        Text(moonPhase.name)
      }
    }
    .lineLimit(1)
    .minimumScaleFactor(0.8)
  }

  /// English dates and moon names are several times wider than the glyphs. Side by side
  /// at full size they took two tall lines and squeezed the dial until its glyphs
  /// overlapped, so the moon shows as an icon (its name is read by VoiceOver) next to a
  /// one-line date.
  private var englishHeader: some View {
    HStack(spacing: 6) {
      if let moonPhase {
        Image(systemName: moonPhase.symbol)
          .accessibilityLabel(moonPhase.name)
      }
      Text(date.compactLunarDate(language: displayLanguage))
        .font(footnote)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
    .accessibilityElement(children: .combine)
  }
}

#Preview {
  WatchMainView(
    date: .now,
    wetherData: WeatherData
      .Information(
        moonPhase: .firstQuarter,
        moonRise: Date(),
        moonset: Date(),
        sunrise: Date(),
        sunset: Date(),
        noon: Date(),
        midnight: Date(),
        temperatureHigh: .init(value: 1, unit: .celsius),
        temperatureLow: .init(value: 1, unit: .celsius),
        condition: ""
      )
  )
}
