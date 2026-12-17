//
//  MarketingCaptureTests.swift
//
//  Raw captures for fastlane/marketing_screenshots.py (2.87.0 set, see
//  docs/screenshot-plan-2.87.0.md). NOT part of any target. To run it:
//
//  1. Copy the repo to the scratchpad (rsync, no .git) and, in the copy only:
//     - replace TianganDizhiUITests/ScreenTests.swift with this file;
//     - in TianganDizhi/Tabs/Knowledge/BaziView.swift, seed the birth date from the launch
//       environment (test7Bazi needs it; the repo app has no such hook):
//         @State private var birthDate = ProcessInfo.processInfo.environment["CAPTURE_BAZI"]
//           .flatMap(Double.init).map(Date.init(timeIntervalSince1970:)) ?? Date()
//  2. Per simulator and language run prep_simulator.sh (system language, 09:41 time zone,
//     status bar, location). The app's clock follows the SYSTEM time zone set at boot with
//     SIMCTL_CHILD_TZ; launchEnvironment["TZ"] is ignored.
//  3. iPad only, once: testVFullScreenApps (otherwise the status bar shows the app name).
//  4. Widgets, once per simulator in English: testWPlaceWidgets (iPhone) or testZWidgets steps
//     (iPad stack removal), then testWidgetsShot per language with HOME_PAGES = the page.
//  5. Then, per language and device:
//
//    TEST_RUNNER_CAPTURE_DIR=<repo>/fastlane/captures/zh-Hant/iphone \
//    TEST_RUNNER_CAPTURE_LANG=zh-Hant \
//    xcodebuild test -scheme TianganDizhi -destination 'platform=iOS Simulator,id=<udid>' \
//      -only-testing:TianganDizhiUITests/MarketingCaptureTests
//
//  CAPTURE_LANG is zh-Hant, zh-Hans, en or es-ES. Install the app once before granting
//  location, or the location alert covers the clock.
//

import XCTest

final class MarketingCaptureTests: XCTestCase {

  private var app: XCUIApplication!
  private let env = ProcessInfo.processInfo.environment
  private var language: String { env["CAPTURE_LANG"] ?? "zh-Hant" }

  override func setUpWithError() throws {
    continueAfterFailure = false
    app = XCUIApplication()
    app.launchArguments += ["UITestMode"]
    let locale = ["zh-Hant": "zh_TW", "zh-Hans": "zh_CN", "en": "en_US", "es-ES": "es_ES"][language] ?? "en_US"
    app.launchArguments += ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
    // The 09:41 clock comes from the system time zone (prep_simulator.sh); a TZ in
    // launchEnvironment does not reach the app.
    app.launch()
  }

  // MARK: Shots (file names are the SHOTS keys in marketing_screenshots.py)

  func test1Clock() throws {
    sleep(3)  // weather and sun times
    save("clock")
  }

  func test2Share() throws {
    let share = app.buttons[label(["zh-Hant": "分享圖片", "zh-Hans": "分享图片", "en": "Share as Image", "es-ES": "Compartir como imagen"])]
    XCTAssertTrue(share.waitForExistence(timeout: 10))
    share.tap()
    // Picker order: 今日, 建除, 節氣. Chinese shows the 建除 card (art + 宜忌); English and
    // Spanish the 節氣 card, whose text is translated (the 建除 prose is Chinese only).
    let segments = app.segmentedControls.firstMatch.buttons
    XCTAssertTrue(segments.firstMatch.waitForExistence(timeout: 5))
    segments.element(boundBy: language.hasPrefix("zh") ? 1 : min(2, segments.count - 1)).tap()
    sleep(2)
    save("share")
  }

  func test4JieqiGallery() throws {
    open("tiangandizhi://widget?kind=Jieqi&family=capture")
    sleep(3)  // the gallery scrolls to the current term
    save("jieqi_gallery")
  }

  func test5JieqiPage() throws {
    open("tiangandizhi://widget?kind=Jieqi&family=capture&term=\(env["CAPTURE_TERM"] ?? "dongzhi")")
    sleep(3)
    save("jieqi_page")
  }

  func test6Festivals() throws {
    open("tiangandizhi://widget?kind=SpecialDay&family=capture")
    sleep(3)
    save("festivals")
  }

  func test8Gua() throws {
    let tab = app.buttons[label(["zh-Hant": "卦", "zh-Hans": "卦", "en": "Gua", "es-ES": "Gua"])].firstMatch
    XCTAssertTrue(tab.waitForExistence(timeout: 10))
    tab.tap()
    let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@ OR label CONTAINS %@", "十二辟卦", "Sovereign", "exagramas")).firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 5))
    row.tap()
    sleep(2)
    save("gua")
  }


  func test7Bazi() throws {
    app.terminate()
    // 26 Nov 1990 09:30 on the simulator's clock (all five elements).
    let birth = Calendar.current.date(from: DateComponents(year: 1990, month: 11, day: 26, hour: 9, minute: 30))!
    app.launchEnvironment["CAPTURE_BAZI"] = String(birth.timeIntervalSince1970)
    app.launch()
    let tab = app.buttons[label(["zh-Hant": "天干地支", "zh-Hans": "天干地支", "en": "Stems & Branches", "es-ES": "Ganzhi"])].firstMatch
    XCTAssertTrue(tab.waitForExistence(timeout: 10))
    tab.tap()
    let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@ OR label CONTAINS %@", "四柱八字", "Four Pillars", "Cuatro Pilares")).firstMatch
    if !row.waitForExistence(timeout: 3) { app.swipeUp() }
    XCTAssertTrue(row.waitForExistence(timeout: 5))
    row.tap()
    // Read the birth time as China time, so the hour pillar matches 09:30 (巳).
    let toggle = app.switches.firstMatch
    XCTAssertTrue(toggle.waitForExistence(timeout: 5))
    if (toggle.value as? String) != "1" { toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap() }
    sleep(2)
    save("bazi")
  }

  /// Places the widgets on the Home Screen (English system language). Dumps each step.
  func testZWidgets() throws {
    continueAfterFailure = true
    app.terminate()
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    XCUIDevice.shared.press(.home); sleep(2)
    func dump(_ n: String) {
      guard let dir = env["CAPTURE_DIR"] else { return }
      try? sb.debugDescription.write(toFile: dir + "/sb_\(n).txt", atomically: true, encoding: .utf8)
      try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir + "/sb_\(n).png"))
    }
    sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 1.6); sleep(1)
    dump("1_longpress")
    let steps = (env["WIDGET_STEPS"] ?? "").split(separator: "|")
    for (i, step) in steps.enumerated() {
      let parts = step.split(separator: "=", maxSplits: 1).map(String.init)
      switch parts[0] {
      case "tap": let e = sb.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR identifier == %@", parts[1], parts[1])).firstMatch; if e.waitForExistence(timeout: 4) { e.tap() }
      case "type": sb.typeText(parts[1])
      case "cell": let e = sb.cells[parts[1]].firstMatch; if e.waitForExistence(timeout: 4) { e.tap() }
      case "btn": let e = sb.buttons[parts[1]].firstMatch; if e.waitForExistence(timeout: 4) { e.tap() }
      case "pagesw": sb.swipeLeft()
      case "swl": sb.swipeLeft()
      case "coord": let xy = parts[1].split(separator: ",").map { Double($0)! }; sb.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: xy[0], dy: xy[1])).tap()
      case "wait": sleep(UInt32(parts[1]) ?? 1)
      default: break
      }
      sleep(1); dump("\(i + 2)_\(parts[0])")
    }
  }


  /// Places the large 時辰 dial, small 節氣 and small 時辰 widgets at the top of Home Screen
  /// page 1, in place of the stock Maps and Calendar widgets. Run ONCE per simulator while its system language is English.
  func testWPlaceWidgets() throws {
    app.terminate()
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    func tapLabel(_ label: String, _ file: StaticString = #filePath, _ line: UInt = #line) {
      let q = sb.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR label == %@", label, " " + label))
      _ = q.firstMatch.waitForExistence(timeout: 6)
      let hit = q.allElementsBoundByIndex.last { $0.isHittable } ?? (q.firstMatch.exists ? q.firstMatch : nil)
      if hit == nil {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: (env["CAPTURE_DIR"] ?? "/tmp") + "/fail_\(label).png"))
        try? sb.debugDescription.write(toFile: (env["CAPTURE_DIR"] ?? "/tmp") + "/fail_\(label).txt", atomically: true, encoding: .utf8)
      }
      XCTAssertNotNil(hit, "no \(label)", file: file, line: line)
      hit?.tap(); sleep(2)
    }
    XCUIDevice.shared.press(.home); sleep(2)
    sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 1.6); sleep(1)
    // Remove the stock Maps and Calendar widgets at the top of page 1 (iPhone: left, then
    // right; no confirmation). WIDGET_DELETE_X lists the x positions of their delete buttons.
    for x in (env["WIDGET_DELETE_X"] ?? "0,200").split(separator: ",").compactMap({ Double($0) }) {
      let delete = sb.buttons.matching(identifier: "DeleteButton").allElementsBoundByIndex
        .first { $0.frame.minY < 150 && $0.frame.minX >= x && $0.frame.minX < x + 100 }
      delete?.tap(); sleep(2)
      // The Calendar widget is a stack and asks first.
      let remove = sb.buttons["Remove"].firstMatch
      if remove.exists { remove.tap(); sleep(2) }
    }
    // Gallery pages: 0 small 時辰, 2 large dial, 4 small 節氣. Added last = top.
    func enterEditMode() {
      if sb.buttons["Edit"].firstMatch.waitForExistence(timeout: 3) { return }
      sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 1.6); sleep(1)
      let menu = sb.descendants(matching: .any).matching(NSPredicate(format: "label == 'Edit Home Screen'")).firstMatch
      if menu.waitForExistence(timeout: 2) { menu.tap(); sleep(1) }
    }
    for page in [0, 4, 2] {
      enterEditMode()
      tapLabel("Edit")
      tapLabel("Add Widget")
      let search = sb.searchFields["Search Widgets"].firstMatch
      XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap()
      sb.typeText("天干地支"); sleep(2)
      sb.cells["天干地支"].firstMatch.tap(); sleep(2)
      for _ in 0 ..< page { sb.swipeLeft(); sleep(1) }
      tapLabel("Add Widget")
    }
    tapLabel("Done")
    try? sb.debugDescription.write(toFile: (env["CAPTURE_DIR"] ?? "/tmp") + "/sb_after.txt", atomically: true, encoding: .utf8)
  }

  /// The Home Screen page with the widgets, in the system language.
  func testWidgetsShot() throws {
    app.terminate()
    XCUIDevice.shared.press(.home); sleep(1)
    XCUIDevice.shared.press(.home); sleep(2)
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    // "Allow widgets from 天干地支 to use your location?" (first time only).
    for label in ["Allow", "允許", "允许", "Permitir"] where sb.buttons[label].exists { sb.buttons[label].tap(); sleep(2) }
    for _ in 0 ..< (Int(env["HOME_PAGES"] ?? "0") ?? 0) { sb.swipeLeft(); sleep(1) }
    sleep(3)
    save("widgets")
  }


  /// iPad: Settings > Multitasking & Gestures > Full Screen Apps (no window chrome, no app
  /// name in the status bar). English system language.
  func testVFullScreenApps() throws {
    app.terminate()
    let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    settings.launch(); sleep(2)
    let row = settings.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Multitasking'")).firstMatch
    if !row.waitForExistence(timeout: 3) { settings.swipeUp() }
    XCTAssertTrue(row.waitForExistence(timeout: 5)); row.tap(); sleep(2)
    let dir = env["CAPTURE_DIR"] ?? "/tmp"
    try? settings.debugDescription.write(toFile: dir + "/settings_mt.txt", atomically: true, encoding: .utf8)
    let full = settings.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Full Screen'")).firstMatch
    XCTAssertTrue(full.waitForExistence(timeout: 5)); full.tap(); sleep(2)
    try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir + "/settings_mt.png"))
    settings.terminate()
  }

  // MARK: Helpers

  private func label(_ byLanguage: [String: String]) -> String {
    byLanguage[language] ?? byLanguage["en"]!
  }

  private func open(_ string: String) {
    app.open(URL(string: string)!)
  }

  /// Saves the whole screen (status bar included) at native resolution.
  private func save(_ name: String) {
    let png = XCUIScreen.main.screenshot().pngRepresentation
    let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
    if let dir = env["CAPTURE_DIR"] {
      try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
      try? png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }
  }
}
