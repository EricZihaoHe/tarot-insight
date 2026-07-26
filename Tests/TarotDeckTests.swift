import XCTest

@testable import ArcanaCore

final class TarotDeckTests: XCTestCase {
  func testDeckContainsSeventyEightUniqueCardsAndImages() {
    XCTAssertEqual(TarotDeck.all.count, 78)
    XCTAssertEqual(Set(TarotDeck.all.map(\.id)).count, 78)
    XCTAssertEqual(Set(TarotDeck.all.map(\.imageName)).count, 78)
    XCTAssertEqual(
      Set(TarotDeck.all.map(\.imageName)),
      Set((1...78).map { "tarot_\($0)" })
    )
  }

  func testTenCardDrawDoesNotRepeatCards() {
    let draws = TarotDeck.all.shuffled().prefix(10).map(DrawnCard.random)
    XCTAssertEqual(draws.count, 10)
    XCTAssertEqual(Set(draws.map(\.id)).count, 10)
  }

  func testDailyDrawIsStableForTheSameDate() throws {
    let date = try XCTUnwrap(
      Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 7, day: 23)))
    XCTAssertEqual(TarotDeck.dailyDraw(on: date), TarotDeck.dailyDraw(on: date))
  }

  func testReversedDrawUsesReversedMeaning() throws {
    let card = try XCTUnwrap(TarotDeck.all.first)
    let draw = DrawnCard(card: card, isReversed: true)
    XCTAssertEqual(draw.activeMeaning, card.reversedMeaning)
    XCTAssertEqual(draw.orientationName, "Reversed")
  }

  func testLocalOracleUsesDrawOrientation() async throws {
    let card = try XCTUnwrap(TarotDeck.all.first)
    let draw = DrawnCard(card: card, isReversed: true)
    let result = try await LocalOracleService().interpretation(
      for: OracleContext(draws: [draw], mood: nil, recentReflectionSummaries: [])
    )
    XCTAssertTrue(result.contains(card.reversedMeaning))
  }
}
