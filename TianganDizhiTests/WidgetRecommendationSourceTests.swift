import Foundation
import Testing

/// `AppIntentRecommendation(intent:description:)` has a `Text` overload, and a
/// string literal picks it. WidgetKit then reads the text back with
/// `Text.stringValue`, which traps on a localized key with arguments: the watch
/// widget extension crashed on every launch in 2.82.0 that way. Widget
/// recommendations must pass a resolved `String` (`String(localized:)`).
///
/// The widget providers live in extension targets the tests can't import, so
/// this reads their sources.
@Suite struct WidgetRecommendationSourceTests {

  // MARK: Internal

  @Test(.enabled(if: sourcesAvailable, "Reads the widget sources from the source checkout"))
  func recommendationsDoNotPassStringLiterals() throws {
    let regex = #/IntentRecommendation\s*\([^)]*description:\s*"/#
    var offenders = [String]()
    for folder in Self.widgetFolders {
      let root = Self.repositoryRoot.appending(path: folder)
      let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
        .compactMap { $0 as? URL }
        .filter { $0.pathExtension == "swift" } ?? []
      for file in files {
        let source = try String(contentsOf: file, encoding: .utf8)
        if source.contains(regex) {
          offenders.append(file.path.replacingOccurrences(of: Self.repositoryRoot.path + "/", with: ""))
        }
      }
    }
    #expect(offenders.isEmpty, "Pass String(localized:) as the recommendation description: \(offenders)")
  }

  // MARK: Private

  private static let repositoryRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  private static let widgetFolders = ["ShiChen", "ShichenWatch", "ShichenMacWidget"]

  /// Xcode Cloud runs tests without the source checkout.
  private static let sourcesAvailable = FileManager.default.fileExists(
    atPath: repositoryRoot.appending(path: "ShichenWatch").path)
}
