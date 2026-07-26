import Foundation

public struct OracleContext: Sendable {
  public let draws: [DrawnCard]
  public let mood: Mood?
  public let recentReflectionSummaries: [String]

  public init(draws: [DrawnCard], mood: Mood?, recentReflectionSummaries: [String]) {
    self.draws = draws
    self.mood = mood
    self.recentReflectionSummaries = recentReflectionSummaries
  }
}

public protocol OracleInterpreting: Sendable {
  func interpretation(for context: OracleContext) async throws -> String
}

public enum OracleError: LocalizedError {
  case backendNotConfigured
  case invalidResponse

  public var errorDescription: String? {
    switch self {
    case .backendNotConfigured: "The Oracle backend has not been configured."
    case .invalidResponse: "The Oracle returned an unreadable response."
    }
  }
}

public actor RemoteOracleService: OracleInterpreting {
  private let session: URLSession
  private let endpoint: URL?

  public init(
    session: URLSession = .shared,
    endpoint: URL? = Bundle.main.object(forInfoDictionaryKey: "ORACLE_API_BASE_URL").flatMap {
      URL(string: $0 as? String ?? "")
    }
  ) {
    self.session = session
    self.endpoint = endpoint
  }

  public func interpretation(for context: OracleContext) async throws -> String {
    guard let endpoint else { throw OracleError.backendNotConfigured }
    var request = URLRequest(url: endpoint.appending(path: "v1/oracle/readings"))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 30
    request.httpBody = try JSONEncoder().encode(OracleRequest(context: context))

    let (data, response) = try await session.data(for: request)
    guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
      throw OracleError.invalidResponse
    }
    let result = try JSONDecoder().decode(OracleResponse.self, from: data)
    guard (400...600).contains(result.interpretation.split(whereSeparator: \.isWhitespace).count)
    else { throw OracleError.invalidResponse }
    return result.interpretation
  }
}

public struct LocalOracleService: OracleInterpreting {
  public init() {}

  public func interpretation(for context: OracleContext) async throws -> String {
    let names = context.draws.map { "\($0.card.name) (\($0.orientationName))" }.joined(
      separator: context.draws.count == 1 ? "" : ", ")
    let movement = context.draws.compactMap { $0.card.keywords.first?.lowercased() }.joined(
      separator: ", then ")
    let moodLine =
      context.mood.map {
        "You arrived feeling \($0.rawValue.lowercased()). Let that feeling be information, not a verdict."
      } ?? "You arrived without naming a mood; silence can also be honest information."
    let meanings = context.draws.map(\.activeMeaning).joined(separator: " ")
    return
      "A small light gathers around \(names).\n\nTogether, these cards trace a movement through \(movement). They do not describe a fixed destination. They invite you to notice the relationship between what has shaped you, what is alive now, and the direction your present choices may open.\n\n\(moodLine) \(meanings)\n\nNothing here asks you to surrender your judgment. Perhaps the most useful reading is the one that helps you name what you already sense and meet it with greater compassion.\n\nThe Oracle leaves you with one question: \(context.draws.last?.card.reflectionQuestion ?? "What needs your attention?")"
  }
}

private struct OracleRequest: Encodable {
  let philosophy = "Cards do not predict the future. They help the user understand the present."
  let cards: [CardPayload]
  let mood: String?
  let recentReflectionSummaries: [String]

  init(context: OracleContext) {
    cards = context.draws.map(CardPayload.init)
    mood = context.mood?.rawValue
    recentReflectionSummaries = Array(context.recentReflectionSummaries.prefix(5))
  }
}

private struct CardPayload: Encodable {
  let name: String
  let orientation: String
  let uprightMeaning: String
  let reversedMeaning: String
  let activeMeaning: String
  let symbolism: String
  let reflectionQuestion: String

  init(draw: DrawnCard) {
    name = draw.card.name
    orientation = draw.orientationName
    uprightMeaning = draw.card.uprightMeaning
    reversedMeaning = draw.card.reversedMeaning
    activeMeaning = draw.activeMeaning
    symbolism = draw.card.symbolism
    reflectionQuestion = draw.card.reflectionQuestion
  }
}

private struct OracleResponse: Decodable { let interpretation: String }
