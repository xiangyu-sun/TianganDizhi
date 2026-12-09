//
//  ShareCardViews.swift
//  TianganDizhi
//
//  The cards themselves. They are drawn once into a PNG by `ShareCardRenderer`, so they
//  use a fixed palette (never the dark/light scheme) and fixed point sizes (never
//  Dynamic Type). Fonts are system fonts: Weibei is licensed to Apple and must not end
//  up in a picture people post (docs/fonts.md), and the bundled LXGW WenKai TC lives in
//  the widget extensions only.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - ShareCardPalette

/// Xuan paper, ink, cinnabar and gold: the app's look, fixed so a card reads the same
/// whichever appearance the phone that made it was in.
enum ShareCardPalette {
  static let paper = Color(red: 0.969, green: 0.945, blue: 0.886)
  static let paperDeep = Color(red: 0.910, green: 0.862, blue: 0.760)
  static let ink = Color(red: 0.137, green: 0.122, blue: 0.110)
  static let inkSoft = Color(red: 0.137, green: 0.122, blue: 0.110).opacity(0.62)
  static let cinnabar = Color(red: 0.690, green: 0.200, blue: 0.157)
  static let jade = Color(red: 0.200, green: 0.404, blue: 0.318)
  static let indigo = Color(red: 0.160, green: 0.220, blue: 0.360)
  static let gold = Color(red: 0.722, green: 0.569, blue: 0.282)
}

// MARK: - ShareCardMetrics

enum ShareCardMetrics {
  /// The card's size in points; rendered at 2x it is 1080 x 1350 pixels, the 4:5
  /// portrait that WeChat Moments, 小紅書 and Instagram all show without cropping.
  static let size = CGSize(width: 540, height: 675)
  static let scale: CGFloat = 2
  static let horizontalPadding: CGFloat = 46
}

private func cardFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
  .system(size: size, weight: weight, design: .serif)
}

// MARK: - ShareCardView

/// Draws `card`. The size is fixed at ``ShareCardMetrics/size``.
struct ShareCardView: View {
  let card: ShareCard

  var body: some View {
    Group {
      switch card {
      case .today(let content): TodayCardView(content: content)
      case .specialDay(let content): SpecialDayCardView(content: content)
      case .hexagram(let content): HexagramCardView(content: content)
      }
    }
    .environment(\.colorScheme, .light)
    .environment(\.dynamicTypeSize, .large)
    .environment(\.locale, Locale(identifier: card.language.identifier))
  }
}

private extension ShareCard {
  var language: DisplayLanguage {
    switch self {
    case .today(let content): content.language
    case .specialDay(let content): content.language
    case .hexagram(let content): content.language
    }
  }
}

// MARK: - ShareCardCanvas

/// The paper, the gold frame and the footer every card shares.
private struct ShareCardCanvas<Content: View>: View {
  let accent: Color
  /// Centre the content between the top and the footer, for cards with little to say.
  var centersContent = false
  @ViewBuilder var content: Content

  var body: some View {
    ZStack {
      LinearGradient(
        colors: [ShareCardPalette.paper, ShareCardPalette.paperDeep],
        startPoint: .top,
        endPoint: .bottom)
      // A faint seal-ring watermark behind the content.
      Circle()
        .stroke(accent.opacity(0.07), lineWidth: 46)
        .frame(width: 520, height: 520)
        .offset(x: 170, y: -170)
      RoundedRectangle(cornerRadius: 6)
        .stroke(ShareCardPalette.gold.opacity(0.7), lineWidth: 1.5)
        .padding(16)
      VStack(spacing: 0) {
        if centersContent { Spacer(minLength: 8) }
        content
          .padding(.horizontal, ShareCardMetrics.horizontalPadding)
          .padding(.top, centersContent ? 0 : 50)
        Spacer(minLength: 8)
        ShareCardFooter(accent: accent)
          .padding(.horizontal, ShareCardMetrics.horizontalPadding)
          .padding(.bottom, 38)
      }
    }
    .frame(width: ShareCardMetrics.size.width, height: ShareCardMetrics.size.height)
    .clipped()
  }
}

// MARK: - ShareCardFooter

private struct ShareCardFooter: View {
  let accent: Color

  var body: some View {
    VStack(spacing: 12) {
      Rectangle()
        .fill(ShareCardPalette.gold.opacity(0.6))
        .frame(height: 1)
      HStack(spacing: 10) {
        TaijiMark()
          .frame(width: 26, height: 26)
        Text(verbatim: "TianganDizhi · 天干地支")
          .font(cardFont(16, weight: .semibold))
          .foregroundStyle(ShareCardPalette.ink)
        Spacer()
        Text(verbatim: "App Store")
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(accent)
      }
    }
  }
}

/// A small 太極 drawn with shapes: the app icon is an Icon Composer file that can't be
/// read back as an image.
private struct TaijiMark: View {
  var body: some View {
    GeometryReader { proxy in
      let size = min(proxy.size.width, proxy.size.height)
      let ink = ShareCardPalette.ink
      let paper = ShareCardPalette.paper
      ZStack {
        Circle().fill(paper)
        Circle().fill(ink).clipShape(LeftHalf())
        Circle().fill(paper).frame(width: size / 2, height: size / 2).offset(y: -size / 4)
        Circle().fill(ink).frame(width: size / 2, height: size / 2).offset(y: size / 4)
        Circle().fill(ink).frame(width: size / 8, height: size / 8).offset(y: -size / 4)
        Circle().fill(paper).frame(width: size / 8, height: size / 8).offset(y: size / 4)
        Circle().stroke(ink, lineWidth: 1)
      }
      .frame(width: size, height: size)
    }
  }

  private struct LeftHalf: Shape {
    func path(in rect: CGRect) -> Path {
      Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width / 2, height: rect.height))
    }
  }
}

// MARK: - Pieces

private struct CardTag: View {
  let text: String
  let color: Color

  var body: some View {
    Text(text)
      .font(cardFont(15, weight: .bold))
      .foregroundStyle(ShareCardPalette.paper)
      .padding(.horizontal, 12)
      .padding(.vertical, 4)
      .background(color, in: RoundedRectangle(cornerRadius: 4))
  }
}

// MARK: - TodayCardView

struct TodayCardView: View {
  let content: TodayCardContent

  var body: some View {
    ShareCardCanvas(accent: ShareCardPalette.cinnabar) {
      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .firstTextBaseline) {
          CardTag(text: content.heading, color: ShareCardPalette.cinnabar)
          Spacer(minLength: 12)
          Text(content.gregorianDate)
            .font(cardFont(15))
            .foregroundStyle(ShareCardPalette.inkSoft)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }

        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Text(content.lunarDate)
            .font(cardFont(25, weight: .bold))
            .lineLimit(2)
            .minimumScaleFactor(0.6)
          if let god = content.twelveGod {
            Text(god)
              .font(cardFont(15, weight: .semibold))
              .foregroundStyle(ShareCardPalette.cinnabar)
              .padding(.horizontal, 7)
              .padding(.vertical, 1)
              .overlay(RoundedRectangle(cornerRadius: 4).stroke(ShareCardPalette.cinnabar, lineWidth: 1))
              .lineLimit(1)
              .minimumScaleFactor(0.7)
          }
        }
        .foregroundStyle(ShareCardPalette.ink)
        .padding(.top, 26)

        HStack(spacing: 22) {
          Text(content.shichenGlyph)
            .font(cardFont(132, weight: .heavy))
            .foregroundStyle(ShareCardPalette.cinnabar)
            .frame(width: 188, height: 188)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(ShareCardPalette.cinnabar.opacity(0.55), lineWidth: 2))
          VStack(alignment: .leading, spacing: 6) {
            Text(content.shichenName)
              .font(cardFont(30, weight: .bold))
              .lineLimit(1)
              .minimumScaleFactor(0.6)
            Text(content.ke)
              .font(cardFont(22, weight: .semibold))
              .foregroundStyle(ShareCardPalette.cinnabar)
              .lineLimit(1)
              .minimumScaleFactor(0.6)
            Text(content.hourRange)
              .font(.system(size: 16, weight: .medium, design: .monospaced))
              .foregroundStyle(ShareCardPalette.inkSoft)
            Text(content.alias)
              .font(cardFont(16))
              .foregroundStyle(ShareCardPalette.inkSoft)
              .lineLimit(2)
              .minimumScaleFactor(0.7)
          }
          .foregroundStyle(ShareCardPalette.ink)
        }
        .padding(.top, 28)

        VStack(alignment: .leading, spacing: 4) {
          if let festival = content.festival {
            Text(festival)
              .font(cardFont(22, weight: .bold))
              .foregroundStyle(ShareCardPalette.cinnabar)
          }
          Text(content.jieqi)
            .font(cardFont(content.festival == nil ? 22 : 17, weight: content.festival == nil ? .bold : .regular))
            .foregroundStyle(content.festival == nil ? ShareCardPalette.jade : ShareCardPalette.inkSoft)
          Text(content.mansion)
            .font(cardFont(15))
            .foregroundStyle(ShareCardPalette.inkSoft)
        }
        .lineLimit(2)
        .minimumScaleFactor(0.6)
        .padding(.top, 28)

        if let almanac = content.almanac {
          VStack(alignment: .leading, spacing: 10) {
            almanacRow(label: almanac.doLabel, text: almanac.doText, color: ShareCardPalette.jade)
            almanacRow(label: almanac.dontLabel, text: almanac.dontText, color: ShareCardPalette.cinnabar)
            if let note = almanac.chineseOnlyNote {
              Text(note)
                .font(.system(size: 12))
                .foregroundStyle(ShareCardPalette.inkSoft)
            }
          }
          .padding(.top, 22)
        }
      }
    }
  }

  private func almanacRow(label: String, text: String, color: Color) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
      Text(label)
        .font(cardFont(17, weight: .bold))
        .foregroundStyle(ShareCardPalette.paper)
        .lineLimit(1)
        .fixedSize()
        .frame(width: content.language.isChinese ? 34 : 90)
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(color, in: RoundedRectangle(cornerRadius: 4))
      Text(text)
        .font(cardFont(17))
        .foregroundStyle(ShareCardPalette.ink)
        .lineLimit(3)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

// MARK: - SpecialDayCardView

struct SpecialDayCardView: View {
  let content: SpecialDayCardContent

  var body: some View {
    ShareCardCanvas(accent: accent, centersContent: content.artworkName == nil) {
      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .firstTextBaseline) {
          CardTag(text: content.category, color: accent)
          Spacer(minLength: 12)
          Text(content.daysText)
            .font(cardFont(17, weight: .bold))
            .foregroundStyle(accent)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }

        Text(content.name)
          .font(cardFont(content.artworkName == nil ? 76 : 64, weight: .heavy))
          .foregroundStyle(ShareCardPalette.ink)
          .lineLimit(2)
          .minimumScaleFactor(0.45)
          .padding(.top, 22)

        Text(content.dateText)
          .font(cardFont(16))
          .foregroundStyle(ShareCardPalette.inkSoft)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
          .padding(.top, 6)

        if let artwork = content.artworkName {
          Image(artwork)
            .resizable()
            .scaledToFill()
            .frame(width: ShareCardMetrics.size.width - 2 * ShareCardMetrics.horizontalPadding, height: 236)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(ShareCardPalette.gold.opacity(0.7), lineWidth: 1))
            .padding(.top, 18)
        } else {
          Rectangle()
            .fill(accent.opacity(0.5))
            .frame(width: 56, height: 3)
            .padding(.top, 22)
        }

        if let pentad = content.pentad {
          Text(pentad)
            .font(cardFont(16, weight: .semibold))
            .foregroundStyle(accent)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.top, 14)
        }

        if !content.detail.isEmpty {
          Text(content.detail)
            .font(cardFont(content.artworkName == nil ? 21 : 18))
            .foregroundStyle(ShareCardPalette.ink)
            .lineSpacing(content.artworkName == nil ? 8 : 5)
            .lineLimit(content.artworkName == nil ? 9 : 4)
            .minimumScaleFactor(0.8)
            .padding(.top, 12)
        }
        if let note = content.chineseOnlyNote {
          Text(note)
            .font(.system(size: 12))
            .foregroundStyle(ShareCardPalette.inkSoft)
            .padding(.top, 6)
        }
      }
    }
  }

  private var accent: Color {
    switch content.kind {
    case .festival: ShareCardPalette.cinnabar
    case .jieqi: ShareCardPalette.jade
    case .custom: ShareCardPalette.indigo
    }
  }
}

// MARK: - HexagramCardView

struct HexagramCardView: View {
  let content: HexagramCardContent

  var body: some View {
    ShareCardCanvas(accent: ShareCardPalette.indigo) {
      VStack(spacing: 0) {
        HStack(alignment: .firstTextBaseline) {
          CardTag(text: content.caption, color: ShareCardPalette.indigo)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
          Spacer(minLength: 12)
          Text(content.monthText)
            .font(cardFont(20, weight: .bold))
            .foregroundStyle(ShareCardPalette.cinnabar)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }

        hexagramLines
          .padding(.top, 48)

        Text(content.name)
          .font(cardFont(content.name.count > 2 ? 72 : 96, weight: .heavy))
          .foregroundStyle(ShareCardPalette.ink)
          .lineLimit(1)
          .minimumScaleFactor(0.5)
          .padding(.top, 36)

        if !content.gloss.isEmpty {
          Text(content.gloss)
            .font(cardFont(20, weight: .semibold))
            .foregroundStyle(ShareCardPalette.indigo)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .padding(.top, 4)
        }

        Text(content.numberText)
          .font(cardFont(16))
          .foregroundStyle(ShareCardPalette.inkSoft)
          .padding(.top, 8)
      }
      .frame(maxWidth: .infinity)
    }
  }

  /// Six bars, the first line at the bottom. Without known lines the hexagram's
  /// Unicode symbol stands in.
  @ViewBuilder
  private var hexagramLines: some View {
    if content.lines.count == 6 {
      VStack(spacing: 18) {
        ForEach((0..<6).reversed(), id: \.self) { index in
          HexagramLine(isYang: content.lines[index])
        }
      }
    } else {
      Text(content.symbol)
        .font(.system(size: 150))
        .foregroundStyle(ShareCardPalette.ink)
    }
  }
}

private struct HexagramLine: View {
  let isYang: Bool

  var body: some View {
    let width: CGFloat = 230
    let height: CGFloat = 20
    if isYang {
      Rectangle()
        .fill(ShareCardPalette.ink)
        .frame(width: width, height: height)
    } else {
      HStack(spacing: 28) {
        Rectangle().fill(ShareCardPalette.ink)
        Rectangle().fill(ShareCardPalette.ink)
      }
      .frame(width: width, height: height)
    }
  }
}
