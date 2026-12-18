//
//  ContentView.swift
//  TianganDizhi
//
//  Created by 孙翔宇 on 25/03/2020.
//  Copyright © 2020 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI
#if !os(watchOS)
import StoreKit
#endif
#if os(iOS)
import UIKit
#endif

// MARK: - ContentView

struct ContentView: View {

  @EnvironmentObject var fontProvider: FontProvider
  @EnvironmentObject var router: AppRouter

  @AppStorage(Constants.hasCompletedOnboarding, store: Constants.sharedUserDefault)
  var hasCompletedOnboarding = false

  #if !os(watchOS)
  @AppStorage(Constants.customHolidays, store: Constants.sharedUserDefault)
  private var customHolidayData = Data()
  @AppStorage(Constants.useGTM8, store: Constants.sharedUserDefault)
  private var useGTM8 = false
  @Environment(\.scenePhase) private var scenePhase
  #endif

  #if !os(watchOS)
  @Environment(\.requestReview) private var requestReview
  #endif

  #if os(iOS)
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @State private var rootWidth: CGFloat = 0
  #endif

  var body: some View {
    TabView(selection: $router.selectedTab) {
      MainView()
        .tabItem {
          Image(systemName: "clock.fill")
          Text("時辰")
        }
        .tag(AppTab.shichen)
      KnowledgeView()
        .tabItem {
          Image(systemName: "moon.stars.fill")
          Text("天干地支")
        }
        .tag(AppTab.knowledge)
      GuaListView()
        .tabItem {
          Image(systemName: "sun.max.fill")
          Text("卦")
        }
        .tag(AppTab.gua)
      ChartListView()
        .tabItem {
          Image(systemName: "chart.bar.xaxis")
          Text("綜合圖示")
        }
        .tag(AppTab.chart)
      SettingsView()
        .tabItem {
          Image(systemName: "gear.circle.fill")
          Text("設置")
        }
        .tag(AppTab.settings)
    }
    .environment(\.titleFont, fontProvider.titleFont)
    .environment(\.title2Font, fontProvider.title2Font)
    .environment(\.title3Font, fontProvider.title3Font)
    .environment(\.largeTitleFont, fontProvider.largeTitleFont)
    .environment(\.bodyFont, fontProvider.bodyFont)
    .environment(\.headlineFont, fontProvider.headlineFont)
    .environment(\.footnote, fontProvider.footnoteFont)
    .environment(\.calloutFont, fontProvider.calloutFont)
    #if os(iOS)
    // Larger layouts (the 時辰 clock's padding, the 辟卦 grids) only when there is
    // room: a regular-width iPad wider than the iPad mini's 744pt. Split View and
    // Slide Over drop back to compact.
    .environment(\.shouldScaleFont, horizontalSizeClass == .regular && rootWidth > 744)
    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { rootWidth = $0 }
    #endif
    #if os(iOS)
    .onAppear {
      applyUIKitFontAppearance(useSystemFont: fontProvider.useSystemFont)
    }
    .onChange(of: fontProvider.useSystemFont) { _, newValue in
      applyUIKitFontAppearance(useSystemFont: newValue)
    }
    .onChange(of: fontProvider.isWeibeiAvailable) { _, _ in
      applyUIKitFontAppearance(useSystemFont: fontProvider.useSystemFont)
    }
    #endif
    #if !os(watchOS)
    .task(id: onboardingSettled) { await recordActiveDayAndAskIfLoyal() }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active, onboardingSettled, !Self.isUITesting { ReviewPrompter().recordActiveDay() }
    }
    .onReceive(NotificationCenter.default.publisher(for: ReviewPrompter.momentNotification)) { _ in
      Task { await askForReviewIfDue(loyalOnly: false, after: Self.reviewMomentDelay) }
    }
    #endif
    #if !os(watchOS)
    .task { await refreshHolidayReminders() }
    .onChange(of: customHolidayData) { _, _ in
      Task { await refreshHolidayReminders() }
    }
    .onChange(of: useGTM8) { _, _ in
      Task { await refreshHolidayReminders() }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active { Task { await refreshHolidayReminders() } }
    }
    #endif
    #if os(iOS)
    .fullScreenCover(
      isPresented: Binding(
        get: { !hasCompletedOnboarding && !Self.isUITesting },
        set: { _ in }))
    {
      OnboardingView()
        .environmentObject(fontProvider)
        .interactiveDismissDisabled(true)
    }
    #endif
  }

  // MARK: Private

  #if !os(watchOS)
  private func refreshHolidayReminders() async {
    await CustomHolidayReminderScheduler.reschedule(CustomHolidayStore.decode(customHolidayData))
  }
  #endif

  #if !os(watchOS)
  /// A beat after a detail screen is closed, so the prompt lands in the pause, not on the tap.
  private static let reviewMomentDelay: Duration = .seconds(2)
  /// For people with no moments (widget and watch users), the app must have been in use for
  /// this long before the loyal fallback asks.
  private static let reviewLoyalDelay: Duration = .seconds(60)

  /// Onboarding covers the app on iOS until it is finished; never ask over it.
  private var onboardingSettled: Bool {
    #if os(iOS)
    hasCompletedOnboarding
    #else
    true
    #endif
  }

  /// Counts today as an active day (once per day, however many launches or windows), then,
  /// after the app has been in use for a minute, lets a loyal user be asked.
  private func recordActiveDayAndAskIfLoyal() async {
    guard onboardingSettled, !Self.isUITesting else { return }
    ReviewPrompter().recordActiveDay()
    await askForReviewIfDue(loyalOnly: true, after: Self.reviewLoyalDelay)
  }

  private func askForReviewIfDue(loyalOnly: Bool, after delay: Duration) async {
    guard onboardingSettled, !Self.isUITesting else { return }
    do { try await Task.sleep(for: delay) } catch { return }
    let prompter = ReviewPrompter()
    guard prompter.shouldRequestReview(loyalOnly: loyalOnly) else { return }
    prompter.markRequested()
    requestReview()
  }
  #endif

  /// UI tests launch with this argument; it suppresses first-launch interruptions
  /// (onboarding cover, review prompt) that would otherwise sit on top of the app.
  private static var isUITesting: Bool {
    ProcessInfo.processInfo.arguments.contains("UITestMode")
  }

  #if os(iOS)
  private func applyUIKitFontAppearance(useSystemFont: Bool) {
    if useSystemFont {
      UINavigationBar.appearance().largeTitleTextAttributes = [
        .font: UIFont.systemFont(ofSize: 34, weight: .bold)
      ]
      UITabBarItem.appearance().setTitleTextAttributes(
        [.font: UIFont.systemFont(ofSize: 12, weight: .medium)], for: []
      )
    } else {
      UINavigationBar.appearance().largeTitleTextAttributes = [
        .font: FontManager.safeUIFont(size: 34)
      ]
      UITabBarItem.appearance().setTitleTextAttributes(
        [.font: FontManager.safeUIFont(size: 12)], for: []
      )
    }
  }
  #endif
}

#Preview {
  ContentView()
    .environmentObject(FontProvider())
    .environmentObject(AppRouter())
}
