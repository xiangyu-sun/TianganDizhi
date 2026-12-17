//
//  MenuBarContentView.swift
//  TianganDizhi
//
//  Enhanced menu bar experience for macOS
//

import ChineseAstrologyCalendar
import SwiftUI
import WidgetKit

#if os(macOS)
struct MenuBarContentView: View {
  @ObservedObject var weatherData = WeatherData.shared
  @EnvironmentObject var router: AppRouter
  @Environment(\.openWindow) private var openWindow
  @AppStorage(Constants.useTranditionalNaming, store: Constants.sharedUserDefault)
  var useTranditionalNaming = false
  @AppStorage(Constants.displayMoonPhaseOnWidgets, store: Constants.sharedUserDefault)
  var displayMoonPhase = true
  @Environment(\.displayLanguage) private var displayLanguage

  var body: some View {
    TimelineView(.everyMinute) { context in
      let date = context.date
      VStack(spacing: 12) {
        compactClockView(date: date)

        Divider()

        currentShichenInfo(date: date)

        Divider()

        infoSection(date: date)

        Divider()

        quickActions
      }
      .padding()
      .frame(width: 280)
    }
    // A menu-bar-only user never opens MainView, which is the only other place
    // that refreshes weather — so the weather row never appeared for them. The
    // fetch is throttled by WeatherData's cache (1 km / 1 hour).
    .task {
      guard let location = try? await LocationManager.shared.startLocationUpdate() else { return }
      _ = try? await weatherData.dailyForecast(for: location)
    }
  }

  // MARK: - Compact Clock View

  private func compactClockView(date: Date) -> some View {
    VStack(spacing: 8) {
      if let shichen = date.shichen {
        ZStack {
          Circle()
            .stroke(lineWidth: 2)
            .foregroundStyle(.secondary.opacity(0.3))
            .frame(width: 120, height: 120)

          ForEach(Dizhi.allCases, id: \.self) { dizhi in
            let isCurrent = dizhi == shichen.dizhi
            let angle = Angle(degrees: Double(dizhi.rawValue) * 30 - 90)

            Circle()
              .fill(isCurrent ? Color.accentColor : Color.secondary.opacity(0.4))
              .frame(width: isCurrent ? 12 : 6, height: isCurrent ? 12 : 6)
              .offset(y: -50)
              .rotationEffect(angle)
          }

          VStack(spacing: 2) {
            Text(shichen.dizhi.chineseCharacter)
              .font(.title2.bold())
            Text(shichen.keText(language: displayLanguage))
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }
      }
    }
  }

  // MARK: - Current Shichen Info

  private func currentShichenInfo(date: Date) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      if let shichen = date.shichen {
        HStack {
          Text("時辰")
            .font(.caption)
            .foregroundStyle(.secondary)
          Spacer()
          Text(shichen.dizhi.localizedHourName(in: displayLanguage))
            .font(.subheadline)
        }

        HStack {
          Text("別名")
            .font(.caption)
            .foregroundStyle(.secondary)
          Spacer()
          Text(shichen.dizhi.aliasName.converted(to: displayLanguage))
            .font(.subheadline)
        }

        if let god = date.twelveGod() {
          HStack {
            Text("十二神")
              .font(.caption)
              .foregroundStyle(.secondary)
            Spacer()
            Text(god.localizedName(in: displayLanguage))
              .font(.subheadline)
          }
        }
      }
    }
  }

  // MARK: - Info Section

  private func infoSection(date: Date) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Image(systemName: "calendar")
          .foregroundStyle(Color.accentColor)
        // A tap opens the term's page in the main window.
        Button {
          if let term = date.displayedJieqi?.jieqi {
            router.pendingKnowledgeRoutes = [.jieqiList, .jieqiDetail(term)]
            router.selectedTab = .knowledge
            openMainWindow()
          }
        } label: {
          Text(date.jieQiDisplayText(language: displayLanguage))
            .font(.subheadline)
            .lineLimit(2)
        }
        .buttonStyle(.plain)
      }

      if displayMoonPhase, let moonphase = date.chineseDay()?.moonPhase {
        HStack {
          Image(systemName: moonphase.moonPhase.symbolName)
            .foregroundStyle(Color.accentColor)
          VStack(alignment: .leading, spacing: 2) {
            Text(moonphase.name(traditionnal: useTranditionalNaming, language: displayLanguage))
              .font(.subheadline)
            if let gua = moonphase.gua {
              Text(gua.description(in: displayLanguage))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
        }
      }

      if let weather = weatherData.forcastedWeather {
        HStack {
          Image(systemName: "cloud.sun")
            .foregroundStyle(Color.accentColor)
          Text(weather.condition)
            .font(.subheadline)
          Spacer()
          Text(MeasurmentFormatterManager.buildTemperatureDescription(high: weather.temperatureHigh, low: weather.temperatureLow))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  // MARK: - Quick Actions

  private var quickActions: some View {
    VStack(spacing: 6) {
      Button(action: openMainWindow) {
        HStack {
          Image(systemName: "app.badge")
          Text("打開主視窗")
          Spacer()
          Text("⌘O")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
      .buttonStyle(.plain)
      .keyboardShortcut("o")

      Button(action: copyCurrentInfo) {
        HStack {
          Image(systemName: "doc.on.doc")
          Text("複製時辰資訊")
          Spacer()
          Text("⌘C")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
      .buttonStyle(.plain)
      .keyboardShortcut("c")

      Button(action: openSettings) {
        HStack {
          Image(systemName: "gearshape")
          Text("設置")
          Spacer()
          Text("⌘,")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
      .buttonStyle(.plain)
      .keyboardShortcut(",")

      Divider()

      Button(action: quitApp) {
        HStack {
          Image(systemName: "power")
          Text("退出")
          Spacer()
          Text("⌘Q")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
      .buttonStyle(.plain)
      .keyboardShortcut("q")
    }
  }

  // MARK: - Actions

  /// Brings the main window forward, reopening it if the user closed it. Matched
  /// by `canBecomeMain` rather than title: the title is the localized display
  /// name (天干地支), and the menu bar's own panel can't become main.
  private func openMainWindow() {
    NSApplication.shared.activate()
    if let window = NSApplication.shared.windows.first(where: \.canBecomeMain) {
      window.makeKeyAndOrderFront(nil)
    } else {
      openWindow(id: TianganDizhiApp.mainWindowID)
    }
  }

  private func copyCurrentInfo() {
    let date = Date()
    let dateInfo = date.lunarDateWithZodiac(language: displayLanguage)
    let shichenInfo = date.shichen?.dizhi.localizedHourName(in: displayLanguage) ?? ""
    let godInfo = date.twelveGod()?.localizedName(in: displayLanguage) ?? ""
    let jieqiInfo = date.jieQiDisplayText(language: displayLanguage)

    let fullInfo: String
    if displayLanguage.isChinese {
      fullInfo = """
      日期：\(dateInfo)
      時辰：\(shichenInfo)
      十二神：\(godInfo)
      節氣：\(jieqiInfo)
      """
    } else {
      // The labels reuse the catalog's existing words (時辰, 十二神) and sentences.
      fullInfo = [
        String(localized: "日期：\(dateInfo)"),
        "\(String(localized: "時辰")): \(shichenInfo)",
        "\(String(localized: "十二神")): \(godInfo)",
        String(localized: "節氣：\(jieqiInfo)"),
      ].joined(separator: "\n")
    }

    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()
    pasteboard.setString(fullInfo, forType: .string)
  }

  /// Settings live in the main window's 設置 tab — the app has no Settings
  /// scene, so the old private `showSettingsWindow:` selector did nothing.
  private func openSettings() {
    router.selectedTab = .settings
    openMainWindow()
  }

  private func quitApp() {
    NSApplication.shared.terminate(nil)
  }
}

#Preview {
  MenuBarContentView()
    .environmentObject(AppRouter())
    .frame(width: 280)
}

#endif
