//
//  WidgetDeepLink.swift
//  TianganDizhi
//
//  Created by Xiangyu Sun on 04/09/26.
//  Copyright © 2026 孙翔宇. All rights reserved.
//

import ChineseAstrologyCalendar
import SwiftUI
import WidgetKit

// MARK: - WidgetDeepLink

/// The `tiangandizhi://widget?kind=…&family=…` contract shared by the widget
/// extensions (which emit it via `widgetURL`) and the app (which routes on it).
///
/// Both halves live here so the query keys can never drift apart.
enum WidgetDeepLink {

  // MARK: Internal

  static let scheme = "tiangandizhi"
  static let host = "widget"

  /// The `family` value in widget deep links. Add cases, never rename existing
  /// ones: URLs built by an installed widget must keep parsing.
  static func name(for family: WidgetFamily) -> String {
    switch family {
    case .systemSmall: "systemSmall"
    case .systemMedium: "systemMedium"
    case .systemLarge: "systemLarge"
    case .systemExtraLarge: "systemExtraLarge"
    #if !os(watchOS)
    // iOS/macOS 27. Without it the family fell to `@unknown default` and was
    // reported as "unknown", then bucketed as a home-screen widget.
    case .systemExtraLargePortrait: "systemExtraLargePortrait"
    #endif
    case .accessoryCircular: "accessoryCircular"
    case .accessoryRectangular: "accessoryRectangular"
    case .accessoryInline: "accessoryInline"
    case .accessoryCorner: "accessoryCorner"
    @unknown default: "unknown"
    }
  }

  /// `term` is the solar term the widget shows (its `Jieqi.slug`), so the tap can open
  /// that term's page. Omit it for widgets that are not about one term.
  static func url(kind: String, family: WidgetFamily, term: Jieqi? = nil) -> URL? {
    var components = URLComponents()
    components.scheme = scheme
    components.host = host
    var items = [
      URLQueryItem(name: "kind", value: kind),
      URLQueryItem(name: "family", value: name(for: family)),
    ]
    if let term {
      items.append(URLQueryItem(name: "term", value: term.slug))
    }
    components.queryItems = items
    return components.url
  }

  /// Reads back a URL produced by `url(kind:family:term:)`. Returns nil for any other
  /// link so unrelated deep links keep their existing handling. Links from widgets
  /// placed before `term` existed, or with an unknown slug, parse with `term == nil`.
  static func parse(_ url: URL) -> (kind: String, family: String, term: Jieqi?)? {
    guard
      url.scheme == scheme,
      url.host == host,
      let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
      let kind = components.queryItems?.first(where: { $0.name == "kind" })?.value
    else {
      return nil
    }
    let family = components.queryItems?.first(where: { $0.name == "family" })?.value ?? "unknown"
    let term = components.queryItems?.first(where: { $0.name == "term" })?.value.flatMap(Jieqi.init(slug:))
    return (kind, family, term)
  }
}

// MARK: - WidgetDeepLinkModifier

private struct WidgetDeepLinkModifier: ViewModifier {
  let kind: String
  let term: Jieqi?

  @Environment(\.widgetFamily) private var family

  func body(content: Content) -> some View {
    #if os(watchOS)
    // The watch app has no URL routing, and complications
    // already launch it on tap. Leave that behaviour untouched.
    content
    #else
    content.widgetURL(WidgetDeepLink.url(kind: kind, family: family, term: term))
    #endif
  }
}

extension View {
  /// Makes a tap on this widget open the app on the matching screen, carrying the
  /// widget's kind and family so the tap can be attributed. A 節氣 widget also passes
  /// the term it shows.
  func widgetDeepLink(kind: String, term: Jieqi? = nil) -> some View {
    modifier(WidgetDeepLinkModifier(kind: kind, term: term))
  }
}
