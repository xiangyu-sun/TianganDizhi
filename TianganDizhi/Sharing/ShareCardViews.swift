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
      case .twelveGod(let content): TwelveGodCardView(content: content)
      }
    }
    .environment(\.shareCardSeason, card.season)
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
    case .twelveGod(let content): content.language
    }
  }
}

// MARK: - ShareCardCanvas

extension EnvironmentValues {
  /// The season the card being drawn is painted for.
  @Entry var shareCardSeason: ShareCardSeason = .winter
}

/// The paper, the frame and the footer every card shares.
private struct ShareCardCanvas<Content: View>: View {
  let accent: Color
  /// Centre the content between the top and the footer, for cards with little to say.
  var centersContent = false
  @ViewBuilder var content: Content

  @Environment(\.shareCardSeason) private var season

  var body: some View {
    ZStack {
      ShareCardBackground(season: season)
      VStack(spacing: 0) {
        if centersContent { Spacer(minLength: 8) }
        content
          .padding(.horizontal, ShareCardMetrics.horizontalPadding)
          .padding(.top, centersContent ? 0 : 50)
        Spacer(minLength: 8)
        ShareCardFooter(accent: accent)
          .padding(.horizontal, ShareCardMetrics.horizontalPadding)
          .padding(.bottom, 34)
      }
    }
    .frame(width: ShareCardMetrics.size.width, height: ShareCardMetrics.size.height)
    .clipped()
  }
}

// MARK: - ShareCardBackground

/// 宣紙 with a season painted on it, in five quiet layers: the paper and its grain, a
/// 水墨 range of far mountains, the season's motif in the top corner, and a double gold
/// frame with 回紋 corners. Everything stays faint where text sits.
struct ShareCardBackground: View {
  let season: ShareCardSeason

  var body: some View {
    ZStack {
      // 1. Paper, its fibres, and edges a shade warmer, as old paper is.
      LinearGradient(colors: [season.paperTop, season.paperBottom], startPoint: .top, endPoint: .bottom)
      // The grain tile at 48 points, as the app's xuanPaper shader draws it, and as
      // faint: overlay keeps mid grey neutral, so it only shades the paper either way.
      Image("paperGrain")
        .resizable(resizingMode: .tile)
        .frame(width: ShareCardMetrics.size.width / grainScale, height: ShareCardMetrics.size.height / grainScale)
        .scaleEffect(grainScale)
        .frame(width: ShareCardMetrics.size.width, height: ShareCardMetrics.size.height)
        .blendMode(.overlay)
        .opacity(0.22)
      PaperFibres(color: season.wash)
      RadialGradient(
        colors: [.clear, season.wash.opacity(0.10)],
        center: .center,
        startRadius: 240,
        endRadius: 470)

      // 2. Far mountains in ink wash, misting out at their feet.
      InkMountains(season: season)
        .frame(height: 300)
        .frame(maxHeight: .infinity, alignment: .bottom)

      // 3. The season's motif, coming in from the top corner.
      SeasonMotif(season: season)
        .frame(width: 270, height: 270)
        // Mist over the heading and title rows (the date sits in this corner, and
        // long English titles wrap into it), so the motif never runs behind text;
        // it comes into full ink below them.
        .mask(LinearGradient(
          stops: [
            .init(color: .black.opacity(0.35), location: 0),
            .init(color: .black.opacity(0.12), location: 0.22),
            .init(color: .black.opacity(0.18), location: 0.42),
            .init(color: .black, location: 0.62),
          ],
          startPoint: .top,
          endPoint: .bottom))
        .opacity(season.motifOpacity)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

      // 4. A double gold frame with 回紋 corners.
      ShareCardFrame(lineWidth: season == .newYear ? 2.2 : 1.5)
    }
    .frame(width: ShareCardMetrics.size.width, height: ShareCardMetrics.size.height)
    .clipped()
  }

  /// The 128-pixel grain tile drawn 48 points wide.
  private let grainScale: CGFloat = 48 / 128
}

/// Short, faint fibres laid in the paper, from a fixed seed so every card is the same.
private struct PaperFibres: View {
  let color: Color

  var body: some View {
    Canvas { context, size in
      var state: UInt64 = 0x9E37_79B9_7F4A_7C15
      func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 11) / Double(1 << 53)
      }
      for _ in 0..<140 {
        let start = CGPoint(x: next() * size.width, y: next() * size.height)
        let angle = next() * .pi
        let length = 8 + next() * 26
        let bend = (next() - 0.5) * 10
        let end = CGPoint(x: start.x + cos(angle) * length, y: start.y + sin(angle) * length)
        let control = CGPoint(x: (start.x + end.x) / 2 + bend, y: (start.y + end.y) / 2 - bend)
        var fibre = Path()
        fibre.move(to: start)
        fibre.addQuadCurve(to: end, control: control)
        context.stroke(fibre, with: .color(color.opacity(0.05 + next() * 0.07)), lineWidth: 0.4 + next() * 0.5)
      }
    }
  }
}

extension ShareCardSeason {
  /// The wash the season is painted in: 青 for spring, 黛 for summer, 赭 for autumn,
  /// slate for winter, and gold for the New Year.
  var wash: Color {
    switch self {
    case .spring: Color(red: 0.290, green: 0.470, blue: 0.380)
    case .summer: Color(red: 0.160, green: 0.300, blue: 0.340)
    case .autumn: Color(red: 0.600, green: 0.380, blue: 0.180)
    case .winter: Color(red: 0.300, green: 0.340, blue: 0.420)
    case .newYear: ShareCardPalette.gold
    }
  }

  var paperTop: Color {
    switch self {
    case .spring: Color(red: 0.965, green: 0.953, blue: 0.890)
    case .summer: Color(red: 0.962, green: 0.950, blue: 0.900)
    case .autumn: Color(red: 0.972, green: 0.940, blue: 0.872)
    case .winter: Color(red: 0.958, green: 0.952, blue: 0.925)
    case .newYear: Color(red: 0.980, green: 0.938, blue: 0.862)
    }
  }

  var paperBottom: Color {
    switch self {
    case .spring: Color(red: 0.900, green: 0.880, blue: 0.780)
    case .summer: Color(red: 0.888, green: 0.872, blue: 0.790)
    case .autumn: Color(red: 0.918, green: 0.850, blue: 0.730)
    case .winter: Color(red: 0.885, green: 0.870, blue: 0.820)
    case .newYear: Color(red: 0.940, green: 0.835, blue: 0.700)
    }
  }

  var motifOpacity: Double {
    switch self {
    case .spring: 0.30
    case .summer: 0.20
    case .autumn: 0.24
    case .winter, .newYear: 0.34
    }
  }

  /// Phases for the mountain ridges, so each season has its own skyline.
  fileprivate var ridgeSeed: Double {
    switch self {
    case .spring: 0.4
    case .summer: 1.7
    case .autumn: 2.9
    case .winter: 4.1
    case .newYear: 5.3
    }
  }
}

// MARK: Mountains

private struct InkMountains: View {
  let season: ShareCardSeason

  var body: some View {
    ZStack {
      Ridge(seed: season.ridgeSeed, baseline: 0.42, amplitude: 120)
        .fill(LinearGradient(
          colors: [season.wash.opacity(0.10), season.wash.opacity(0.03), .clear],
          startPoint: .top,
          endPoint: .bottom))
        .blur(radius: 2.5)
      Ridge(seed: season.ridgeSeed + 2.2, baseline: 0.70, amplitude: 90)
        .fill(LinearGradient(
          colors: [season.wash.opacity(0.13), season.wash.opacity(0.04), .clear],
          startPoint: .top,
          endPoint: .bottom))
        .blur(radius: 1.2)
    }
  }
}

/// A mountain skyline: a few sines summed and sharpened into peaks.
private struct Ridge: Shape {
  let seed: Double
  /// The skyline's mean height, as a fraction of the rect from the top.
  let baseline: Double
  let amplitude: Double

  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
    for x in stride(from: 0.0, through: Double(rect.width), by: 3) {
      let t = x / Double(rect.width)
      let wave = 0.55 * sin(t * 7.1 + seed)
        + 0.30 * sin(t * 15.3 + seed * 1.9)
        + 0.15 * sin(t * 31.7 + seed * 3.1)
      // Raise the crests and flatten the troughs, as ink mountains are drawn.
      let peak = wave > 0 ? pow(wave, 0.8) : wave * 0.45
      let y = Double(rect.height) * baseline - amplitude * peak
      path.addLine(to: CGPoint(x: rect.minX + x, y: rect.minY + max(0, y)))
    }
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
    path.closeSubpath()
    return path
  }
}

// MARK: Motifs

/// 春柳, 夏荷, 秋月雁, 冬梅 and the New Year's 紅梅, drawn in a 270-point square whose
/// top right is the card's corner.
private struct SeasonMotif: View {
  let season: ShareCardSeason

  var body: some View {
    Canvas { context, size in
      switch season {
      case .spring: drawWillow(in: &context, size: size)
      case .summer: drawLotus(in: &context, size: size)
      case .autumn: drawMoonAndGeese(in: &context, size: size)
      case .winter: drawPlum(in: &context, size: size, blossom: ShareCardPalette.cinnabar)
      case .newYear: drawPlum(in: &context, size: size, blossom: ShareCardPalette.cinnabar)
      }
    }
  }

  private var ink: Color { ShareCardPalette.ink }

  /// Willow strands hanging from a bough along the top.
  private func drawWillow(in context: inout GraphicsContext, size: CGSize) {
    let wash = season.wash
    var bough = Path()
    bough.move(to: CGPoint(x: 30, y: -6))
    bough.addQuadCurve(to: CGPoint(x: size.width + 10, y: 30), control: CGPoint(x: 150, y: 26))
    context.stroke(bough, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))

    let strands: [(x: Double, length: Double, sway: Double)] = [
      (70, 150, -18), (102, 205, -26), (134, 175, -20), (166, 240, -32),
      (198, 190, -22), (228, 225, -28), (256, 165, -16),
    ]
    for strand in strands {
      let start = CGPoint(x: strand.x, y: 14 + (strand.x - 30) * 0.06)
      let end = CGPoint(x: strand.x + strand.sway, y: start.y + strand.length)
      let control = CGPoint(x: strand.x + 6, y: start.y + strand.length * 0.55)
      var path = Path()
      path.move(to: start)
      path.addQuadCurve(to: end, control: control)
      context.stroke(path, with: .color(wash), lineWidth: 1.1)
      for step in stride(from: 0.12, through: 1.0, by: 0.075) {
        let point = quadPoint(start, control, end, step)
        let side: Double = Int(step * 100) % 2 == 0 ? 1 : -1
        var leaf = context
        leaf.translateBy(x: point.x, y: point.y)
        leaf.rotate(by: .degrees(90 + side * 28))
        leaf.fill(Path(ellipseIn: CGRect(x: 0, y: -1.6, width: 11, height: 3.2)), with: .color(wash))
      }
    }
  }

  /// A lotus leaf with its veins, and a bud on a curving stem.
  private func drawLotus(in context: inout GraphicsContext, size: CGSize) {
    let wash = season.wash
    let center = CGPoint(x: 196, y: 70)
    let radius: CGFloat = 100
    context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius * 0.82, width: radius * 2, height: radius * 1.64)), with: .color(wash))
    for index in 0..<14 {
      let angle = Double(index) / 14 * 2 * .pi
      var vein = Path()
      vein.move(to: center)
      vein.addLine(to: CGPoint(x: center.x + cos(angle) * radius * 0.96, y: center.y + sin(angle) * radius * 0.79))
      context.stroke(vein, with: .color(season.paperTop), lineWidth: 1.4)
    }
    context.fill(Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 5, width: 12, height: 10)), with: .color(season.paperTop))

    var stem = Path()
    stem.move(to: CGPoint(x: 140, y: size.height))
    stem.addQuadCurve(to: CGPoint(x: 82, y: 178), control: CGPoint(x: 92, y: 240))
    context.stroke(stem, with: .color(wash), lineWidth: 2.2)
    var bud = Path()
    bud.move(to: CGPoint(x: 82, y: 182))
    bud.addQuadCurve(to: CGPoint(x: 70, y: 138), control: CGPoint(x: 58, y: 168))
    bud.addQuadCurve(to: CGPoint(x: 82, y: 182), control: CGPoint(x: 100, y: 160))
    context.fill(bud, with: .color(ShareCardPalette.cinnabar))
  }

  /// A full moon and wild geese flying across it in a line.
  private func drawMoonAndGeese(in context: inout GraphicsContext, size: CGSize) {
    let wash = season.wash
    context.fill(Path(ellipseIn: CGRect(x: 120, y: 26, width: 124, height: 124)), with: .color(wash.opacity(0.55)))
    let geese: [(x: Double, y: Double, span: Double)] = [
      (96, 150, 15), (122, 136, 13), (148, 124, 12), (70, 168, 13), (44, 184, 11),
    ]
    for goose in geese {
      var path = Path()
      path.move(to: CGPoint(x: goose.x - goose.span, y: goose.y - goose.span * 0.35))
      path.addQuadCurve(to: CGPoint(x: goose.x, y: goose.y), control: CGPoint(x: goose.x - goose.span * 0.45, y: goose.y - goose.span * 0.5))
      path.addQuadCurve(to: CGPoint(x: goose.x + goose.span, y: goose.y - goose.span * 0.55), control: CGPoint(x: goose.x + goose.span * 0.4, y: goose.y - goose.span * 0.55))
      context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }
  }

  /// A plum branch, thick at the corner and thinning to twigs, in blossom.
  private func drawPlum(in context: inout GraphicsContext, size: CGSize, blossom: Color) {
    let limbs: [(points: [CGPoint], width: CGFloat)] = [
      ([CGPoint(x: 286, y: -12), CGPoint(x: 226, y: 42), CGPoint(x: 198, y: 100), CGPoint(x: 152, y: 128), CGPoint(x: 112, y: 182)], 8),
      ([CGPoint(x: 226, y: 42), CGPoint(x: 168, y: 30), CGPoint(x: 128, y: 50)], 4.5),
      ([CGPoint(x: 198, y: 100), CGPoint(x: 226, y: 146), CGPoint(x: 214, y: 196)], 4),
      ([CGPoint(x: 152, y: 128), CGPoint(x: 120, y: 112), CGPoint(x: 92, y: 120)], 3),
    ]
    for limb in limbs {
      for index in 1..<limb.points.count {
        var segment = Path()
        segment.move(to: limb.points[index - 1])
        segment.addLine(to: limb.points[index])
        let taper = limb.width * (1 - CGFloat(index - 1) / CGFloat(limb.points.count) * 0.6)
        context.stroke(segment, with: .color(ink), style: StrokeStyle(lineWidth: taper, lineCap: .round))
      }
    }
    let flowers: [CGPoint] = [
      CGPoint(x: 168, y: 30), CGPoint(x: 128, y: 50), CGPoint(x: 152, y: 128),
      CGPoint(x: 112, y: 182), CGPoint(x: 214, y: 196), CGPoint(x: 238, y: 70), CGPoint(x: 92, y: 120),
    ]
    for (index, center) in flowers.enumerated() {
      let scale: CGFloat = index % 3 == 0 ? 1.15 : 0.9
      for petal in 0..<5 {
        let angle = Double(petal) / 5 * 2 * .pi + Double(index)
        let petalCenter = CGPoint(x: center.x + cos(angle) * 5.5 * scale, y: center.y + sin(angle) * 5.5 * scale)
        let r = 5.2 * scale
        context.fill(Path(ellipseIn: CGRect(x: petalCenter.x - r, y: petalCenter.y - r, width: r * 2, height: r * 2)), with: .color(blossom))
      }
      context.fill(Path(ellipseIn: CGRect(x: center.x - 2, y: center.y - 2, width: 4, height: 4)), with: .color(ShareCardPalette.gold))
    }
    for bud in [CGPoint(x: 206, y: 22), CGPoint(x: 182, y: 112), CGPoint(x: 226, y: 166)] {
      context.fill(Path(ellipseIn: CGRect(x: bud.x - 3.5, y: bud.y - 3.5, width: 7, height: 7)), with: .color(blossom))
    }
  }

  private func quadPoint(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
    let u = 1 - t
    return CGPoint(
      x: u * u * a.x + 2 * u * t * c.x + t * t * b.x,
      y: u * u * a.y + 2 * u * t * c.y + t * t * b.y)
  }
}

// MARK: Frame

/// A gold line, a hairline inside it, and a 回紋 hook in each corner.
private struct ShareCardFrame: View {
  let lineWidth: CGFloat

  private let outer: CGFloat = 16
  private let inner: CGFloat = 22
  private let corner: CGFloat = 30

  var body: some View {
    let gold = ShareCardPalette.gold
    ZStack {
      Rectangle()
        .stroke(gold.opacity(0.75), lineWidth: lineWidth)
        .padding(outer)
      Rectangle()
        .stroke(gold.opacity(0.45), lineWidth: 0.75)
        .padding(inner)
      ForEach(0..<4, id: \.self) { index in
        HuiwenCorner()
          .stroke(gold.opacity(0.85), style: StrokeStyle(lineWidth: 1.4, lineCap: .square, lineJoin: .miter))
          .frame(width: corner, height: corner)
          .scaleEffect(x: index % 2 == 0 ? 1 : -1, y: index < 2 ? 1 : -1)
          .padding(inner)
          .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: [Alignment.topLeading, .topTrailing, .bottomLeading, .bottomTrailing][index])
      }
    }
  }
}

/// One 回紋 hook for a top-left corner: along the edges, then spiralling inward.
private struct HuiwenCorner: Shape {
  func path(in rect: CGRect) -> Path {
    let unit = rect.width / 6
    let points: [(Double, Double)] = [(0, 6), (0, 0), (6, 0), (6, 4), (2, 4), (2, 2), (4, 2)]
    var path = Path()
    for (index, point) in points.enumerated() {
      let p = CGPoint(x: rect.minX + point.0 * unit, y: rect.minY + point.1 * unit)
      if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
    }
    return path
  }
}

// MARK: - ShareCardFooter

private struct ShareCardFooter: View {
  let accent: Color

  var body: some View {
    VStack(spacing: 10) {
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
        SealMark()
          .frame(width: 40, height: 40)
      }
    }
  }
}

/// A 白文 seal reading 天干地支, right column first, with the uneven ink of a real
/// impression. Drawn with shapes and the system serif: Weibei must not go into a
/// shared picture (docs/fonts.md).
private struct SealMark: View {
  var body: some View {
    let paper = ShareCardPalette.paper
    ZStack {
      RoundedRectangle(cornerRadius: 3)
        .fill(ShareCardPalette.cinnabar)
      HStack(spacing: 1) {
        column("地", "支")
        column("天", "干")
      }
      .foregroundStyle(paper)
      // Where the paste didn't take: a few pale flecks near the edge.
      ForEach(Array(flecks.enumerated()), id: \.offset) { _, fleck in
        Circle()
          .fill(paper.opacity(fleck.opacity))
          .frame(width: fleck.size, height: fleck.size)
          .offset(x: fleck.x, y: fleck.y)
      }
    }
    .rotationEffect(.degrees(-4))
  }

  private let flecks: [(x: CGFloat, y: CGFloat, size: CGFloat, opacity: Double)] = [
    (-17, -12, 2.5, 0.7), (16, 15, 3, 0.55), (-15, 17, 2, 0.6), (18, -6, 1.8, 0.5), (2, -18, 2.2, 0.45),
  ]

  private func column(_ top: String, _ bottom: String) -> some View {
    VStack(spacing: -2) {
      Text(verbatim: top)
      Text(verbatim: bottom)
    }
    .font(cardFont(15, weight: .heavy))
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
            AlmanacRow(label: almanac.doLabel, text: almanac.doText, color: ShareCardPalette.jade, isChinese: content.language.isChinese)
            AlmanacRow(label: almanac.dontLabel, text: almanac.dontText, color: ShareCardPalette.cinnabar, isChinese: content.language.isChinese)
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
}

/// A 宜 or 忌 line: a coloured label and the library's text beside it.
private struct AlmanacRow: View {
  let label: String
  let text: String
  let color: Color
  let isChinese: Bool
  var lineLimit = 3

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
      Text(label)
        .font(cardFont(17, weight: .bold))
        .foregroundStyle(ShareCardPalette.paper)
        .lineLimit(1)
        .fixedSize()
        .frame(width: isChinese ? 34 : 90)
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(color, in: RoundedRectangle(cornerRadius: 4))
      Text(text)
        .font(cardFont(17))
        .foregroundStyle(ShareCardPalette.ink)
        .lineLimit(lineLimit)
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

// MARK: - TwelveGodCardView

struct TwelveGodCardView: View {
  let content: TwelveGodCardContent

  var body: some View {
    ShareCardCanvas(accent: ShareCardPalette.cinnabar) {
      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .firstTextBaseline) {
          CardTag(text: content.caption, color: ShareCardPalette.cinnabar)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
          Spacer(minLength: 12)
          Text(content.gregorianDate)
            .font(cardFont(15))
            .foregroundStyle(ShareCardPalette.inkSoft)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }

        HStack(alignment: .top, spacing: 22) {
          VStack(alignment: .leading, spacing: 8) {
            Text(content.name)
              .font(cardFont(92, weight: .heavy))
              .foregroundStyle(ShareCardPalette.cinnabar)
              .lineLimit(1)
              .minimumScaleFactor(0.5)
            if !content.gloss.isEmpty {
              Text(content.gloss)
                .font(cardFont(22, weight: .semibold))
                .foregroundStyle(ShareCardPalette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            Text(content.lunarDate)
              .font(cardFont(16, weight: .semibold))
              .foregroundStyle(ShareCardPalette.inkSoft)
              .lineLimit(3)
              .minimumScaleFactor(0.6)
            Text(content.meaning)
              .font(cardFont(16))
              .foregroundStyle(ShareCardPalette.ink)
              .lineSpacing(4)
              .lineLimit(content.gloss.isEmpty ? 8 : 5)
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, 4)
          }
          .frame(maxWidth: .infinity, alignment: .leading)

          // The page is 2:3 and carries its own border and glyph. It sits on the
          // right, over the season's motif, so the motif never runs behind text.
          Image(content.artworkName)
            .resizable()
            .scaledToFill()
            .frame(width: 212, height: 318)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(ShareCardPalette.gold.opacity(0.7), lineWidth: 1))
        }
        .padding(.top, 24)

        VStack(alignment: .leading, spacing: 8) {
          AlmanacRow(label: content.almanac.doLabel, text: content.almanac.doText, color: ShareCardPalette.jade, isChinese: content.language.isChinese, lineLimit: 2)
          AlmanacRow(label: content.almanac.dontLabel, text: content.almanac.dontText, color: ShareCardPalette.cinnabar, isChinese: content.language.isChinese, lineLimit: 2)
          if let note = content.almanac.chineseOnlyNote {
            Text(note)
              .font(.system(size: 12))
              .foregroundStyle(ShareCardPalette.inkSoft)
          }
        }
        .padding(.top, 20)
      }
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
