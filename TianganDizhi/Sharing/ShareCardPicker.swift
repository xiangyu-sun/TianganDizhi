//
//  ShareCardPicker.swift
//  TianganDizhi
//
//  The 時辰 screen's share sheet: pick one of the day's cards (今日, 建除, 節氣),
//  see it as it will be posted, and share it.
//

import ChineseAstrologyCalendar
import SwiftUI

// MARK: - ShareCardStyle

/// The cards the 時辰 screen can share for a day.
enum ShareCardStyle: String, CaseIterable, Identifiable, Hashable {
  /// The 時辰, lunar date and 宜忌: the text card.
  case today
  /// The day's 建除 god with its page of art.
  case twelveGod
  /// The 節氣 the screen shows (today's, or the next one) with its art.
  case jieqi

  var id: Self { self }

  /// The picker's label for the style.
  func title(language: DisplayLanguage) -> String {
    let bundle = language.localizationBundle
    switch self {
    case .today: return String(localized: "今日", bundle: bundle)
    case .twelveGod: return String(localized: "建除", bundle: bundle, comment: "Share style picker: the card with the day's 建除 god and its art")
    case .jieqi: return String(localized: "節氣", bundle: bundle)
    }
  }

  /// The card of this style for `date`, or `nil` when the day has none.
  func card(for date: Date, language: DisplayLanguage) -> ShareCard? {
    switch self {
    case .today:
      return .today(.make(date: date, language: language))
    case .twelveGod:
      return TwelveGodCardContent.make(date: date, language: language).map(ShareCard.twelveGod)
    case .jieqi:
      // The term the 時辰 screen's 節氣 line names, so the card matches it.
      guard let occurrence = date.displayedJieqi else { return nil }
      return .specialDay(.make(
        jieqi: occurrence.jieqi,
        startDate: occurrence.startDate,
        daysUntil: max(0, occurrence.days(from: date, calendar: .solarTerm)),
        language: language))
    }
  }

  /// Every style that has a card for `date`, in picker order.
  static func cards(for date: Date, language: DisplayLanguage) -> [ShareCardOption] {
    allCases.compactMap { style in style.card(for: date, language: language).map { ShareCardOption(style: style, card: $0) } }
  }
}

/// A style and the card it makes for a day.
struct ShareCardOption: Identifiable, Hashable {
  let style: ShareCardStyle
  let card: ShareCard
  var id: ShareCardStyle { style }
}

// MARK: - ShareCardPickerSheet

/// Lets the person choose which of the day's cards to share, with a live preview.
struct ShareCardPickerSheet: View {
  init(date: Date, language: DisplayLanguage, initialStyle: ShareCardStyle = .today) {
    self.language = language
    let options = ShareCardStyle.cards(for: date, language: language)
    _options = State(initialValue: options)
    _style = State(initialValue: options.contains { $0.style == initialStyle } ? initialStyle : (options.first?.style ?? .today))
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 16) {
        Picker(selection: $style) {
          ForEach(options) { option in
            Text(option.style.title(language: language)).tag(option.style)
          }
        } label: {
          Text("樣式")
        }
        .pickerStyle(.segmented)
        .labelsHidden()

        if let card = selectedCard {
          ShareCardPreview(card: card)
            .frame(maxHeight: .infinity)
            #if os(iOS)
            // Swipe the preview to change the style, as well as the picker.
            .gesture(DragGesture(minimumDistance: 30).onEnded { value in
              step(by: value.translation.width < 0 ? 1 : -1)
            })
            #endif

          ShareCardLink(card: card, language: language)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
      }
      .padding()
      .navigationTitle(Text("選擇分享樣式"))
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
    .frame(minWidth: 440, minHeight: 680)
    #endif
  }

  // MARK: Private

  private let language: DisplayLanguage
  @State private var options: [ShareCardOption]
  @State private var style: ShareCardStyle
  @Environment(\.dismiss) private var dismiss

  private var selectedCard: ShareCard? {
    options.first { $0.style == style }?.card
  }

  private func step(by offset: Int) {
    guard let index = options.firstIndex(where: { $0.style == style }) else { return }
    let next = index + offset
    guard options.indices.contains(next) else { return }
    withAnimation { style = options[next].style }
  }
}

// MARK: - ShareCardPreview

/// A card drawn live and scaled down to fit, as it will look when shared.
struct ShareCardPreview: View {
  let card: ShareCard

  var body: some View {
    GeometryReader { proxy in
      let size = ShareCardMetrics.size
      let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
      ShareCardView(card: card)
        .scaleEffect(scale)
        .frame(width: size.width * scale, height: size.height * scale)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .aspectRatio(ShareCardMetrics.size.width / ShareCardMetrics.size.height, contentMode: .fit)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: card.title))
    .accessibilityAddTraits(.isImage)
  }
}
