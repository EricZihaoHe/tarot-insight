import Foundation
import SwiftData

public enum Arcana: String, Codable, CaseIterable, Sendable {
  case major = "Major Arcana"
  case minor = "Minor Arcana"
}
public enum Suit: String, Codable, CaseIterable, Sendable {
  case wands = "Wands"
  case cups = "Cups"
  case swords = "Swords"
  case pentacles = "Pentacles"
}

public struct TarotCard: Identifiable, Codable, Equatable, Hashable, Sendable {
  public let id: String
  public let name: String
  public let arcana: Arcana
  public let suit: Suit?
  public let number: Int
  public let keywords: [String]
  public let uprightMeaning: String
  public let reversedMeaning: String
  public let symbolism: String
  public let story: String
  public let reflectionQuestion: String
  public let whisper: String

  public var meaning: String { uprightMeaning }
  public var prompt: String { reflectionQuestion }
  public var keywordLine: String { keywords.joined(separator: " · ") }
  public var imageName: String {
    if arcana == .major { return "tarot_\(number + 1)" }
    let base: Int = [.swords: 22, .wands: 36, .cups: 50, .pentacles: 64][suit] ?? 0
    let fileNumber = number == 1 ? base + 14 : base + number - 1
    return "tarot_\(fileNumber)"
  }
}

public struct DrawnCard: Identifiable, Equatable, Hashable, Sendable {
  public let card: TarotCard
  public let isReversed: Bool

  public var id: String { card.id }
  public var orientationName: String { isReversed ? "Reversed" : "Upright" }
  public var activeMeaning: String { isReversed ? card.reversedMeaning : card.uprightMeaning }

  public init(card: TarotCard, isReversed: Bool) {
    self.card = card
    self.isReversed = isReversed
  }

  public static func random(from card: TarotCard) -> DrawnCard {
    DrawnCard(card: card, isReversed: Bool.random())
  }
}

public enum Mood: String, Codable, CaseIterable, Identifiable, Sendable {
  case calm = "Calm"
  case hopeful = "Hopeful"
  case anxious = "Anxious"
  case curious = "Curious"
  case lost = "Lost"
  case excited = "Excited"
  public var id: String { rawValue }
  public var symbol: String {
    [
      "Calm": "water.waves", "Hopeful": "sun.horizon", "Anxious": "wind",
      "Curious": "sparkle.magnifyingglass", "Lost": "moon.haze", "Excited": "sparkles",
    ][rawValue]!
  }
  public var score: Double {
    ["Lost": 1, "Anxious": 2, "Calm": 3, "Curious": 4, "Hopeful": 5, "Excited": 5][rawValue]!
  }
}

@Model public final class ReflectionEntry {
  public var date: Date
  public var cardIDs: [String]
  public var cardNames: [String]
  public var moodRaw: String
  public var interpretation: String
  public var notes: String
  public init(
    date: Date = .now, cards: [TarotCard], mood: Mood?, interpretation: String, notes: String = ""
  ) {
    self.date = date
    cardIDs = cards.map(\.id)
    cardNames = cards.map(\.name)
    moodRaw = mood?.rawValue ?? "Unspoken"
    self.interpretation = interpretation
    self.notes = notes
  }

  public init(
    date: Date = .now, draws: [DrawnCard], mood: Mood?, interpretation: String, notes: String = ""
  ) {
    self.date = date
    cardIDs = draws.map(\.card.id)
    cardNames = draws.map { "\($0.card.name) · \($0.orientationName)" }
    moodRaw = mood?.rawValue ?? "Unspoken"
    self.interpretation = interpretation
    self.notes = notes
  }
}

@Model public final class DailyCheckIn {
  @Attribute(.unique) public var dayKey: String
  public var date: Date
  public var moodRaw: String
  public var dailyCardID: String
  public init(dayKey: String, mood: Mood, dailyCardID: String) {
    self.dayKey = dayKey
    date = .now
    moodRaw = mood.rawValue
    self.dailyCardID = dailyCardID
  }
}

public enum TarotDeck {
  public static let all: [TarotCard] = major + Suit.allCases.flatMap(minorCards)
  public static let majorArcana = major

  private static let majorSeeds: [(String, [String], String, String)] = [
    (
      "The Fool", ["Beginnings", "Trust", "Wonder"],
      "a traveler stepping lightly toward an unwritten horizon",
      "What beginning asks for curiosity instead of certainty?"
    ),
    (
      "The Magician", ["Will", "Skill", "Creation"],
      "one hand raised to possibility and one grounded in the world",
      "Which ability is ready to become action?"
    ),
    (
      "The High Priestess", ["Intuition", "Stillness", "Mystery"],
      "a quiet guardian seated between what is known and sensed",
      "What do you already know beneath the noise?"
    ),
    (
      "The Empress", ["Nurture", "Abundance", "Beauty"],
      "a garden flourishing because it has been patiently tended",
      "What deserves gentler care from you?"
    ),
    (
      "The Emperor", ["Structure", "Steadiness", "Boundaries"],
      "a stone throne holding firm beneath an open sky",
      "Where would a clear boundary create safety?"
    ),
    (
      "The Hierophant", ["Tradition", "Learning", "Belonging"],
      "an old doorway carrying the marks of many seekers",
      "Which teaching still serves you—and which has become too small?"
    ),
    (
      "The Lovers", ["Choice", "Union", "Values"],
      "two figures meeting beneath a light that asks for honesty",
      "What choice would align your actions with your values?"
    ),
    (
      "The Chariot", ["Direction", "Resolve", "Momentum"],
      "a traveler guiding opposing forces along one road", "What deserves your focused momentum?"
    ),
    (
      "Strength", ["Courage", "Compassion", "Patience"],
      "gentle hands meeting a wild heart without fear",
      "Where could tenderness be your strongest response?"
    ),
    (
      "The Hermit", ["Solitude", "Wisdom", "Listening"],
      "a lantern carried along a path only one step wide",
      "What becomes audible when you step away from noise?"
    ),
    (
      "Wheel of Fortune", ["Cycles", "Change", "Timing"],
      "a great wheel turning seasons without asking permission",
      "What change can you meet rather than control?"
    ),
    (
      "Justice", ["Truth", "Balance", "Accountability"],
      "a clear blade beside scales that refuse convenient answers",
      "What truth would restore balance?"
    ),
    (
      "The Hanged Man", ["Pause", "Surrender", "Perspective"],
      "a suspended figure finding another view of the same world",
      "What might become clear if you stopped pushing?"
    ),
    (
      "Death", ["Ending", "Release", "Renewal"], "a closed gate with dawn gathering beyond it",
      "What ending could make room for honest renewal?"
    ),
    (
      "Temperance", ["Harmony", "Healing", "Integration"],
      "water moving patiently between two vessels",
      "Which opposites within you are asking to cooperate?"
    ),
    (
      "The Devil", ["Attachment", "Shadow", "Agency"],
      "a loose chain mistaken for something impossible to remove",
      "Which pattern keeps its power because it remains unnamed?"
    ),
    (
      "The Tower", ["Revelation", "Disruption", "Freedom"],
      "lightning revealing the weakness in a beautiful wall",
      "What truth is asking you to rebuild more honestly?"
    ),
    (
      "The Star", ["Hope", "Healing", "Guidance"],
      "clear water poured beneath a patient field of stars",
      "What part of you is waiting to be healed?"
    ),
    (
      "The Moon", ["Dreams", "Uncertainty", "Instinct"],
      "a moonlit path winding between familiar fears",
      "What feeling needs companionship before explanation?"
    ),
    (
      "The Sun", ["Vitality", "Joy", "Clarity"], "warm light making every color easier to see",
      "What joy have you been making too complicated?"
    ),
    (
      "Judgement", ["Awakening", "Calling", "Forgiveness"],
      "a clear note waking what had gone quiet",
      "What would you choose if shame no longer spoke first?"
    ),
    (
      "The World", ["Completion", "Wholeness", "Arrival"],
      "a dancer holding every season inside one circle",
      "What completion deserves to be fully felt?"
    ),
  ]

  private static let major: [TarotCard] = majorSeeds.enumerated().map { index, seed in
    TarotCard(
      id: "major-\(index)", name: seed.0, arcana: .major, suit: nil, number: index,
      keywords: seed.1,
      uprightMeaning:
        "Perhaps \(seed.0) arrives to remind you that \(seed.1[0].lowercased()) can be practiced quietly. You do not need certainty; notice the next honest step.",
      reversedMeaning:
        "When this card turns inward, its gift may feel distant rather than gone. Slow down and notice where \(seed.1[1].lowercased()) has become strained or withheld.",
      symbolism:
        "The image holds \(seed.3.dropLast()), while its light and landscape mirror the inner movement from hesitation toward awareness.",
      story:
        "\(seed.0) appears as \(seed.2). The scene offers no fixed outcome. It is a threshold, asking how you wish to meet this moment.",
      reflectionQuestion: seed.3,
      whisper: "\(seed.1[0]) can begin softly.")
  }

  private static let ranks = [
    "Ace", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Page", "Knight",
    "Queen", "King",
  ]
  private static let suitThemes: [Suit: (String, String, String)] = [
    .wands: (
      "creative fire", "desire and courageous action", "What wants to come alive through you?"
    ),
    .cups: (
      "the moving water of feeling", "connection and emotional truth",
      "Which feeling deserves a kinder welcome?"
    ),
    .swords: (
      "the clear air of thought", "discernment and honest language",
      "Which thought needs to be questioned, not obeyed?"
    ),
    .pentacles: (
      "the patient earth beneath daily life", "body, craft, and material care",
      "What small practice would make life feel more grounded?"
    ),
  ]
  private static let rankThemes = [
    "a first seed", "a meaningful choice", "shared momentum", "a sheltering pause",
    "a necessary tension", "a returning balance", "a test of conviction", "devoted practice",
    "a ripening insight", "a cycle reaching fullness", "a curious messenger", "a determined seeker",
    "a mature inner keeper", "a steady guardian",
  ]

  private static func minorCards(for suit: Suit) -> [TarotCard] {
    let theme = suitThemes[suit]!
    return ranks.enumerated().map { index, rank in
      let name = "\(rank) of \(suit.rawValue)"
      let stage = rankThemes[index]
      return TarotCard(
        id: "\(suit.rawValue.lowercased())-\(index + 1)", name: name, arcana: .minor, suit: suit,
        number: index + 1,
        keywords: [
          stage.capitalized, theme.0.capitalized, index < 5 ? "Emergence" : "Integration",
        ],
        uprightMeaning:
          "The \(name) brings \(stage) into \(theme.1). Perhaps progress here is less about forcing an answer and more about giving your attention a clear, humane direction.",
        reversedMeaning:
          "Reversed, the \(name) may point to \(theme.0) held too tightly or scattered too widely. The invitation is to pause, simplify, and return to what feels sustainable.",
        symbolism:
          "The \(suit.rawValue.lowercased()) express \(theme.0); the \(rank.lowercased()) marks \(stage). Together they trace a movement between inner experience and daily choice.",
        story:
          "In the \(name), \(stage) meets \(theme.0). Nothing is foretold here. The scene simply gives shape to something you may already be carrying.",
        reflectionQuestion: theme.2,
        whisper: "Let \(theme.0) speak without rushing it.")
    }
  }

  public static func dailyCard(on date: Date = .now) -> TarotCard {
    let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
    return all[abs(day) % all.count]
  }

  public static func dailyDraw(on date: Date = .now) -> DrawnCard {
    let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
    return DrawnCard(card: dailyCard(on: date), isReversed: day.isMultiple(of: 2))
  }
}
