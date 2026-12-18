//
//  JieqiPager.swift
//  TianganDizhi
//
//  A horizontal pager through the 24 terms, with a season-tinted scrubber.
//  iOS and macOS only: the watch shows a single page.
//

#if !os(watchOS)
import ChineseAstrologyCalendar
import SwiftUI

// MARK: - JieqiPager

struct JieqiPager: View {

  // MARK: Lifecycle

  init(model: JieqiYearModel, initial: Jieqi) {
    self.model = model
    self.initial = initial
    _selection = State(initialValue: initial)
  }

  // MARK: Internal

  @ObservedObject var model: JieqiYearModel

  var body: some View {
    ScrollView(.horizontal) {
      LazyHStack(spacing: 0) {
        ForEach(terms, id: \.self) { jieqi in
          JieqiPage(model: model, jieqi: jieqi)
            .containerRelativeFrame(.horizontal)
            .id(jieqi)
        }
      }
      .scrollTargetLayout()
    }
    .scrollTargetBehavior(.paging)
    .scrollPosition(id: $selection)
    .scrollIndicators(.hidden)
    .reviewMomentOnClose()
    .background { TexturedBackground() }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      JieqiScrubber(selection: selectedTerm, current: model.current)
    }
    .navigationTitle(Text(verbatim: selectedTerm.wrappedValue.localizedName(in: displayLanguage)))
    #if os(iOS)
    .navigationBarTitleDisplayMode(.inline)
    #endif
    .toolbar {
      #if os(macOS)
      ToolbarItemGroup(placement: .navigation) {
        Button {
          step(-1)
        } label: {
          Label("上一個節氣", systemImage: "chevron.left")
        }
        .disabled(index == 0)
        Button {
          step(1)
        } label: {
          Label("下一個節氣", systemImage: "chevron.right")
        }
        .disabled(index == terms.count - 1)
      }
      #endif
      ShareCardToolbarItem(card: shareCard, language: displayLanguage)
    }
    #if os(macOS)
    .focusable()
    .focusEffectDisabled()
    .onKeyPress(.leftArrow) {
      step(-1)
      return .handled
    }
    .onKeyPress(.rightArrow) {
      step(1)
      return .handled
    }
    #endif
  }

  // MARK: Private

  @State private var selection: Jieqi?
  @Environment(\.displayLanguage) private var displayLanguage

  private let initial: Jieqi
  private let terms = Jieqi.traditionallyOrderedCases

  /// The page in view; the scroll position is briefly `nil` while paging.
  private var selectedTerm: Binding<Jieqi> {
    Binding(
      get: { selection ?? initial },
      set: { selection = $0 })
  }

  private var index: Int {
    terms.firstIndex(of: selectedTerm.wrappedValue) ?? 0
  }

  private func step(_ delta: Int) {
    let target = min(max(index + delta, 0), terms.count - 1)
    withAnimation { selection = terms[target] }
  }

  /// The card for the term in view: today's if it is the term in effect, otherwise its
  /// next start.
  private var shareCard: ShareCard? {
    let jieqi = selectedTerm.wrappedValue
    guard let occurrence = model.shareOccurrence(of: jieqi) else { return nil }
    return .specialDay(.make(
      jieqi: jieqi,
      startDate: occurrence.startDate,
      daysUntil: occurrence.daysUntil,
      language: displayLanguage))
  }
}

// MARK: - JieqiScrubber

/// 24 capsules tinted by season; tap or drag to jump to a term.
struct JieqiScrubber: View {

  @Binding var selection: Jieqi
  var current: Jieqi?

  var body: some View {
    GeometryReader { geometry in
      HStack(spacing: 3) {
        ForEach(terms, id: \.self) { jieqi in
          Capsule()
            .fill(tint(jieqi.season).opacity(jieqi == selection ? 1 : 0.35))
            .overlay {
              if jieqi == current {
                Capsule().stroke(Color.primary, lineWidth: 1.5)
              }
            }
            .frame(height: jieqi == selection ? 12 : 7)
            .frame(maxWidth: .infinity)
        }
      }
      .frame(maxHeight: .infinity)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { value in
            let fraction = value.location.x / max(geometry.size.width, 1)
            let index = min(max(Int(fraction * Double(terms.count)), 0), terms.count - 1)
            if terms[index] != selection {
              selection = terms[index]
            }
          })
    }
    .frame(height: 36)
    .padding(.horizontal)
    .background(.bar)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("二十四節氣"))
    .accessibilityValue(Text(verbatim: selection.localizedName(in: displayLanguage)))
    .accessibilityAdjustableAction { direction in
      guard let index = terms.firstIndex(of: selection) else { return }
      switch direction {
      case .increment: selection = terms[min(index + 1, terms.count - 1)]
      case .decrement: selection = terms[max(index - 1, 0)]
      @unknown default: break
      }
    }
  }

  // MARK: Private

  @Environment(\.displayLanguage) private var displayLanguage

  private let terms = Jieqi.traditionallyOrderedCases

  private func tint(_ season: Season) -> Color {
    switch season {
    case .spring: .green
    case .summer: .red
    case .fall: .orange
    case .winter: .blue
    }
  }
}
#endif
