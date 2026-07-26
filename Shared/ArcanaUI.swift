import ArcanaCore
import SwiftUI
import UIKit

enum ArcanaTheme {
  static let gold = Color(red: 0.89, green: 0.72, blue: 0.38)
  static let violet = Color(red: 0.43, green: 0.31, blue: 0.67)
  static let panel = Color.white.opacity(0.065)
}

struct ArcanaPresentedError: Identifiable {
  let id = UUID()
  let title: String
  let message: String
}

struct CardDetailView: View {
  @EnvironmentObject private var store: ArcanaStore
  @EnvironmentObject private var soundscape: SoundscapeManager
  @Environment(\.dismiss) private var dismiss
  let card: TarotCard
  var isReversed: Bool? = nil
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 22) {
          TarotCardView(card: card)
            .frame(width: 230, height: 360)
            .rotationEffect(.degrees(isReversed == true ? 180 : 0))
          Text(card.name).font(.system(size: 36, weight: .semibold, design: .serif))
          if let isReversed {
            Text(isReversed ? "REVERSED" : "UPRIGHT")
              .font(.caption.bold()).tracking(2).foregroundStyle(ArcanaTheme.gold)
            DetailSection("Your Draw", isReversed ? card.reversedMeaning : card.uprightMeaning)
          }
          Text(card.keywordLine.uppercased()).font(.caption).tracking(1.5).foregroundStyle(
            ArcanaTheme.gold)
          DetailSection("Story", card.story)
          DetailSection("Upright", card.uprightMeaning)
          DetailSection("Reversed", card.reversedMeaning)
          DetailSection("Symbolism", card.symbolism)
          VStack(spacing: 10) {
            Image(systemName: "questionmark.circle")
            Text(card.reflectionQuestion).font(.title3.bold()).multilineTextAlignment(.center)
          }.glassPanel()
        }.padding(20)
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() } }
        ToolbarItemGroup(placement: .topBarTrailing) {
          ShareLink(
            item:
              "\(card.name)\n“\(card.whisper)”\n\nArcana — Cards don't predict your future. They help you understand your present."
          ) { Image(systemName: "square.and.arrow.up") }
          Button {
            store.toggleFavorite(card)
            soundscape.play(.tap)
          } label: {
            Image(systemName: store.isFavorite(card) ? "star.fill" : "star")
          }
        }
      }
    }
    .onAppear { store.markDiscovered(card) }
  }
}

struct DetailSection: View {
  let title: String
  let text: String
  init(_ title: String, _ text: String) {
    self.title = title
    self.text = text
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title.uppercased()).font(.caption.bold()).tracking(2).foregroundStyle(ArcanaTheme.gold)
      Text(text).font(.system(size: 17, design: .serif)).lineSpacing(5)
    }.frame(maxWidth: .infinity, alignment: .leading).glassPanel()
  }
}

struct TarotCardView: View {
  let card: TarotCard

  var body: some View {
    GeometryReader { proxy in
      ZStack {
        RoundedRectangle(cornerRadius: 18)
          .fill(Color.black)

        if let artwork = TarotArtworkLoader.image(named: card.imageName) {
          Image(uiImage: artwork)
            .resizable()
            .scaledToFill()
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        } else {
          VStack(spacing: 10) {
            Image(systemName: "photo.badge.exclamationmark")
            Text(card.name)
              .font(.caption)
              .multilineTextAlignment(.center)
          }
          .foregroundStyle(ArcanaTheme.gold.opacity(0.8))
          .padding(10)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: 18))
      .overlay(
        RoundedRectangle(cornerRadius: 18).stroke(ArcanaTheme.gold.opacity(0.65), lineWidth: 1)
      )
      .shadow(color: ArcanaTheme.violet.opacity(0.35), radius: 18)
    }
    .accessibilityLabel(card.name)
  }
}

struct TarotCardBack: View {
  var body: some View {
    GeometryReader { proxy in
      ZStack {
        RoundedRectangle(cornerRadius: 18).fill(Color.black)
        if let artwork = TarotArtworkLoader.image(named: "tarot_back") {
          Image(uiImage: artwork)
            .resizable()
            .scaledToFill()
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: 18))
      .overlay(RoundedRectangle(cornerRadius: 18).stroke(ArcanaTheme.gold.opacity(0.6)))
    }
  }
}

@MainActor
enum TarotArtworkLoader {
  private static let cache = NSCache<NSString, UIImage>()

  static func image(named name: String) -> UIImage? {
    if let cached = cache.object(forKey: name as NSString) { return cached }

    let filename = "\(name).jpg"
    let directCandidates = [
      Bundle.main.url(forResource: name, withExtension: "jpg"),
      Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "CardImages"),
      Bundle.main.resourceURL?.appendingPathComponent(filename),
      Bundle.main.resourceURL?.appendingPathComponent("CardImages/\(filename)"),
    ].compactMap { $0 }

    for url in directCandidates {
      if let image = UIImage(contentsOfFile: url.path) {
        cache.setObject(image, forKey: name as NSString)
        return image
      }
    }

    guard let resourceURL = Bundle.main.resourceURL,
      let enumerator = FileManager.default.enumerator(
        at: resourceURL, includingPropertiesForKeys: nil)
    else {
      return nil
    }

    for case let url as URL in enumerator where url.lastPathComponent == filename {
      if let image = UIImage(contentsOfFile: url.path) {
        cache.setObject(image, forKey: name as NSString)
        return image
      }
    }
    return nil
  }
}

struct MysticBackground: View {
  var body: some View {
    ZStack {
      LinearGradient(
        colors: [
          Color(red: 0.02, green: 0.025, blue: 0.07), Color(red: 0.08, green: 0.045, blue: 0.13),
          .black,
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
      RadialGradient(
        colors: [ArcanaTheme.violet.opacity(0.3), .clear], center: .topTrailing, startRadius: 30,
        endRadius: 550)
    }
  }
}
struct ArcanaPressableButtonStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
      .opacity(configuration.isPressed ? 0.82 : 1)
      .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
  }
}

struct ArcanaPlainButtonStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
      .opacity(configuration.isPressed ? 0.84 : 1)
      .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
  }
}

struct ArcanaChipStyle: ButtonStyle {
  let selected: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(selected ? .black : .primary)
      .background(selected ? ArcanaTheme.gold : ArcanaTheme.panel, in: Capsule())
      .overlay(Capsule().stroke(.white.opacity(0.12)))
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
      .opacity(configuration.isPressed ? 0.82 : 1)
      .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
  }
}

struct ArcanaPrimaryButtonStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.headline)
      .foregroundStyle(.black)
      .padding(.horizontal, 22)
      .frame(minHeight: 50)
      .background(ArcanaTheme.gold.opacity(configuration.isPressed ? 0.75 : 1), in: Capsule())
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
      .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
  }
}
extension View {
  func glassPanel() -> some View {
    self.padding(20).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22)).overlay(
      RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.1)))
  }
}
