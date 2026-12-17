import ChineseAstrologyCalendar
import Foundation
import Testing
import WidgetKit
@testable import TianganDizhi

/// A widget tap should land on the screen the widget shows, not just its tab.
@Suite struct AppRouterTests {

  @Test(arguments: ["Jieqi", "JieqiHealth", "com.uriphium.tinagandizhi.countdown.widget"])
  func jieqiWidgetsOpenJieqiList(kind: String) {
    #expect(AppRouter.destination(forWidgetKind: kind) == .knowledge)
    #expect(AppRouter.knowledgeRoute(forWidgetKind: kind) == .jieqiList)
  }

  @Test func festivalWidgetOpensFestivalCalendar() {
    #expect(AppRouter.knowledgeRoute(forWidgetKind: "SpecialDay") == .upcomingFestivals)
  }

  @Test func luckWidgetOpensTwelveGods() {
    #expect(AppRouter.knowledgeRoute(forWidgetKind: "LuckWidget") == .twelveGods)
  }

  /// Every widget routed into 天干地支 must be one the router sends to that tab,
  /// or the pending route would sit unconsumed until the user next visits it.
  @Test(arguments: ["ShiChen", "ShiChenByMinute", "Nongli", "CalendarWidget", "ShiChenStack", "unknown"])
  func timeWidgetsStayOnTabRoot(kind: String) {
    #expect(AppRouter.destination(forWidgetKind: kind) == .shichen)
    #expect(AppRouter.knowledgeRoute(forWidgetKind: kind) == nil)
  }

  // MARK: 節氣 detail links

  @Test(arguments: ["Jieqi", "JieqiHealth", "com.uriphium.tinagandizhi.countdown.widget"])
  func jieqiWidgetWithTermOpensThatTermsPage(kind: String) {
    #expect(AppRouter.knowledgeRoutes(forWidgetKind: kind, term: .winterSolstice) == [.jieqiList, .jieqiDetail(.winterSolstice)])
    // Widgets placed before the link carried a term still land on the list.
    #expect(AppRouter.knowledgeRoutes(forWidgetKind: kind) == [.jieqiList])
  }

  @Test func termIsIgnoredForOtherWidgets() {
    #expect(AppRouter.knowledgeRoutes(forWidgetKind: "SpecialDay", term: .startOfSpring) == [.upcomingFestivals])
    #expect(AppRouter.knowledgeRoutes(forWidgetKind: "LuckWidget", term: .startOfSpring) == [.twelveGods])
    #expect(AppRouter.knowledgeRoutes(forWidgetKind: "ShiChen", term: .startOfSpring).isEmpty)
  }

  @Test func singlePendingRouteStillWorks() {
    let router = AppRouter()
    router.pendingKnowledgeRoute = .twelveGods
    #expect(router.pendingKnowledgeRoutes == [.twelveGods])
    router.pendingKnowledgeRoutes = [.jieqiList, .jieqiDetail(.rainWater)]
    #expect(router.pendingKnowledgeRoute == .jieqiList)
    router.pendingKnowledgeRoute = nil
    #expect(router.pendingKnowledgeRoutes.isEmpty)
  }
}

@Suite struct JieqiSlugTests {

  @Test(arguments: Jieqi.allCases)
  func slugRoundTrips(jieqi: Jieqi) {
    #expect(Jieqi(slug: jieqi.slug) == jieqi)
  }

  @Test func slugMatchesTheArtworkName() {
    for jieqi in Jieqi.allCases {
      #expect(jieqi.slug == jieqi.imageName)
    }
  }

  @Test func unknownSlugIsNil() {
    #expect(Jieqi(slug: "") == nil)
    #expect(Jieqi(slug: "LICHUN") == nil)
    #expect(Jieqi(slug: "springfest") == nil)
  }
}

#if !os(watchOS)
@Suite struct WidgetDeepLinkTermTests {

  @Test func linkWithTermRoundTrips() throws {
    let url = try #require(WidgetDeepLink.url(kind: "Jieqi", family: .systemSmall, term: .startOfWinter))
    let parsed = try #require(WidgetDeepLink.parse(url))
    #expect(parsed.kind == "Jieqi")
    #expect(parsed.family == "systemSmall")
    #expect(parsed.term == .startOfWinter)
  }

  @Test func linkWithoutTermStillParses() throws {
    let url = try #require(WidgetDeepLink.url(kind: "SpecialDay", family: .systemMedium))
    #expect(url.absoluteString.contains("term=") == false)
    let parsed = try #require(WidgetDeepLink.parse(url))
    #expect(parsed.kind == "SpecialDay")
    #expect(parsed.term == nil)
  }

  /// A link from a widget placed before `term` existed.
  @Test func legacyLinkParsesWithoutATerm() throws {
    let url = try #require(URL(string: "tiangandizhi://widget?kind=Jieqi&family=systemSmall"))
    let parsed = try #require(WidgetDeepLink.parse(url))
    #expect(parsed.kind == "Jieqi")
    #expect(parsed.term == nil)
  }

  @Test func unknownTermSlugIsDropped() throws {
    let url = try #require(URL(string: "tiangandizhi://widget?kind=Jieqi&family=systemSmall&term=nonsense"))
    #expect(WidgetDeepLink.parse(url)?.term == nil)
  }

  @Test func widgetLinkWithTermOpensTheTermsPage() throws {
    let url = try #require(WidgetDeepLink.url(kind: "JieqiHealth", family: .systemMedium, term: .majorSnow))
    let widget = try #require(WidgetDeepLink.parse(url))
    #expect(AppRouter.knowledgeRoutes(forWidgetKind: widget.kind, term: widget.term) == [.jieqiList, .jieqiDetail(.majorSnow)])
  }
}
#endif
