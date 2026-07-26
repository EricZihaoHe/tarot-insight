import ArcanaCore
import SwiftData
import SwiftUI
import UIKit

enum Spread: String, CaseIterable, Identifiable {
  case one = "One Card"
  case three = "Three Cards"
  case celtic = "Celtic Cross"
  var id: String { rawValue }
  var count: Int { self == .one ? 1 : self == .three ? 3 : 10 }
}

struct DrawView: View {
  @EnvironmentObject private var store: ArcanaStore
  @EnvironmentObject private var soundscape: SoundscapeManager
  @Environment(\.modelContext) private var context
  @State private var spread: Spread = .one
  @State private var drawn: [DrawnCard] = []
  @State private var revealedIDs: Set<String> = []
  @State private var isShuffling = false
  @State private var showAR = false
  @State private var presentedError: ArcanaPresentedError?
  var body: some View {
    ScrollView {
      VStack(spacing: 28) {
        VStack(spacing: 8) {
          Text("Enter with a question, or simply with attention.").font(
            .system(size: 24, design: .serif)
          ).multilineTextAlignment(.center)
          Text("The Oracle offers perspective, never certainty.").foregroundStyle(.secondary)
        }
        Picker("Spread", selection: $spread) {
          ForEach(Spread.allCases) { Text($0.rawValue).tag($0) }
        }.pickerStyle(.segmented)
        MysticalShuffleDeck(isShuffling: isShuffling)
          .frame(height: 340)
        Button(isShuffling ? "Reading the Stars…" : drawn.isEmpty ? "Shuffle & Draw" : "Draw Again")
        { draw() }
        .buttonStyle(ArcanaPrimaryButtonStyle())
        .disabled(isShuffling)
        .accessibilityIdentifier("drawCardsButton")
        Button {
          showAR = true
        } label: {
          Label("Place a card in your space", systemImage: "arkit")
        }.foregroundStyle(ArcanaTheme.gold)
        if !drawn.isEmpty {
          DrawnCardsLayout(cards: drawn, spread: spread, revealedIDs: $revealedIDs) { draw in
            store.markDiscovered(draw.card)
            soundscape.play(.flip)
          }
          if revealedIDs.count == drawn.count {
            OracleReadingView(cards: drawn, mood: store.mood) { interpretation, notes in
              context.insert(
                ReflectionEntry(
                  draws: drawn, mood: store.mood, interpretation: interpretation, notes: notes))
              do {
                try context.save()
                return true
              } catch {
                context.rollback()
                presentedError = ArcanaPresentedError(
                  title: "Reading Not Saved",
                  message:
                    "Your reading could not be added to the Book. Your cards remain on screen so you can try again."
                )
                return false
              }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
          }
        }
      }.padding(20).padding(.bottom, 24)
    }
    .navigationTitle("Draw")
    .fullScreenCover(isPresented: $showAR) { ARTarotScreen { showAR = false } }
    .alert(item: $presentedError) { error in
      Alert(
        title: Text(error.title), message: Text(error.message), dismissButton: .default(Text("OK")))
    }
    .onChange(of: spread) { _, _ in
      drawn = []
      revealedIDs = []
    }
  }
  private func draw() {
    guard !isShuffling else { return }
    isShuffling = true
    drawn = []
    revealedIDs = []
    soundscape.play(.shuffle)
    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.65) {
      drawn = TarotDeck.all.shuffled().prefix(spread.count).map(DrawnCard.random)
      withAnimation(.spring(response: 0.7, dampingFraction: 0.78)) { isShuffling = false }
      soundscape.play(.draw)
      UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
  }
}

struct MysticalShuffleDeck: View {
  let isShuffling: Bool
  @State private var breathing = false

  var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60, paused: !isShuffling)) { timeline in
      let time = timeline.date.timeIntervalSinceReferenceDate

      ZStack {
        Circle()
          .stroke(
            AngularGradient(
              colors: [
                .clear, ArcanaTheme.gold.opacity(0.8), .clear, ArcanaTheme.violet.opacity(0.75),
                .clear,
              ],
              center: .center
            ),
            style: StrokeStyle(lineWidth: 1.5, dash: [5, 10])
          )
          .frame(width: 300, height: 300)
          .rotationEffect(.degrees(isShuffling ? time * 34 : 0))
          .opacity(isShuffling ? 0.9 : 0.22)

        ForEach(0..<16, id: \.self) { index in
          let angle = (Double(index) / 16 * .pi * 2) + (isShuffling ? time * 0.75 : 0)
          Circle()
            .fill(index.isMultiple(of: 3) ? ArcanaTheme.gold : .white)
            .frame(width: index.isMultiple(of: 3) ? 4 : 2, height: index.isMultiple(of: 3) ? 4 : 2)
            .shadow(color: ArcanaTheme.gold, radius: isShuffling ? 5 : 0)
            .offset(x: cos(angle) * 148, y: sin(angle) * 126)
            .opacity(isShuffling ? 0.9 : 0.25)
        }

        ForEach(0..<9, id: \.self) { index in
          let centered = Double(index - 4)
          let phase = time * 5.2 + Double(index) * 0.72
          let travelingX = sin(phase) * (78 + abs(centered) * 5)
          let travelingY = cos(phase * 1.35) * 15 + centered * 2

          TarotCardBack()
            .frame(width: 178, height: 280)
            .rotation3DEffect(
              .degrees(isShuffling ? cos(phase) * 34 : 0),
              axis: (x: 0, y: 1, z: 0),
              perspective: 0.55
            )
            .rotationEffect(.degrees(isShuffling ? sin(phase * 0.7) * 10 : centered * 1.3))
            .offset(
              x: isShuffling ? travelingX : centered * 3.2,
              y: isShuffling ? travelingY : 0
            )
            .scaleEffect(isShuffling ? 0.93 + cos(phase) * 0.025 : 1)
            .shadow(
              color: isShuffling ? ArcanaTheme.violet.opacity(0.75) : .black.opacity(0.5),
              radius: isShuffling ? 24 : 8,
              x: 0,
              y: 8
            )
            .zIndex(isShuffling ? sin(phase) : Double(index))
        }

        Image(systemName: "sparkles")
          .font(.system(size: 30, weight: .light))
          .foregroundStyle(ArcanaTheme.gold)
          .shadow(color: ArcanaTheme.gold, radius: 12)
          .scaleEffect(isShuffling ? 1.15 + sin(time * 5) * 0.18 : breathing ? 1.08 : 0.9)
          .opacity(isShuffling ? 1 : 0)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .animation(.spring(response: 0.65, dampingFraction: 0.72), value: isShuffling)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(isShuffling ? "The tarot deck is shuffling" : "Tarot deck ready")
    .onAppear { breathing = true }
  }
}

struct RitualCardView: View {
  let draw: DrawnCard
  let isRevealed: Bool
  var isEnabled = true
  let reveal: () -> Void

  var body: some View {
    Button {
      guard !isRevealed, isEnabled else { return }
      reveal()
      UIImpactFeedbackGenerator(style: .light).impactOccurred()
    } label: {
      ZStack {
        TarotCardView(card: draw.card)
          .rotationEffect(.degrees(draw.isReversed ? 180 : 0))
          .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
          .opacity(isRevealed ? 1 : 0)

        TarotCardBack()
          .opacity(isRevealed ? 0 : 1)

        if !isRevealed, isEnabled {
          Image(systemName: "sparkles")
            .font(.title2)
            .foregroundStyle(ArcanaTheme.gold)
            .shadow(color: ArcanaTheme.gold, radius: 12)
        }
      }
      .rotation3DEffect(
        .degrees(isRevealed ? 180 : 0),
        axis: (x: 0, y: 1, z: 0),
        perspective: 0.58
      )
      .scaleEffect(isEnabled ? 1 : 0.96)
      .opacity(isEnabled ? 1 : 0.72)
      .brightness(isRevealed ? 0.07 : 0)
      .saturation(isRevealed ? 1.08 : 1)
      .animation(.easeInOut(duration: 0.72), value: isRevealed)
    }
    .buttonStyle(ArcanaPlainButtonStyle())
    .allowsHitTesting(!isRevealed && isEnabled)
    .accessibilityLabel(
      isRevealed
        ? "\(draw.card.name), \(draw.orientationName)"
        : isEnabled ? "Reveal the next card" : "Reveal the previous card first")
  }
}

struct DrawnCardsLayout: View {
  let cards: [DrawnCard]
  let spread: Spread
  @Binding var revealedIDs: Set<String>
  let onReveal: (DrawnCard) -> Void

  var body: some View {
    VStack(spacing: 30) {
      if spread == .celtic {
        cardRow(Array(cards.prefix(5)), startingAt: 0)
        cardRow(Array(cards.dropFirst(5).prefix(5)), startingAt: 5)
      } else {
        cardRow(cards, startingAt: 0)
      }
    }
    .frame(maxWidth: .infinity, alignment: .center)
    .padding(.vertical, 16)
    .animation(.spring(response: 0.55, dampingFraction: 0.82), value: cards)
  }

  private func cardRow(_ rowCards: [DrawnCard], startingAt offset: Int) -> some View {
    HStack(alignment: .top, spacing: 30) {
      ForEach(Array(rowCards.enumerated()), id: \.element.id) { localIndex, card in
        let index = offset + localIndex
        VStack(spacing: 10) {
          RitualCardView(
            draw: card,
            isRevealed: revealedIDs.contains(card.id),
            isEnabled: cards.prefix(index).allSatisfy { revealedIDs.contains($0.id) }
          ) {
            withAnimation(.easeInOut(duration: 0.7)) { _ = revealedIDs.insert(card.id) }
            onReveal(card)
          }
          .frame(width: 132, height: 220)

          if spread == .three {
            Text(["Past", "Present", "Future"][index])
              .font(.system(size: 15, weight: .semibold, design: .serif))
              .foregroundStyle(ArcanaTheme.gold)
          } else if spread == .celtic {
            Text("\(index + 1)")
              .font(.caption.weight(.bold))
              .foregroundStyle(.black)
              .frame(width: 24, height: 24)
              .background(ArcanaTheme.gold, in: Circle())
          }
          if revealedIDs.contains(card.id) {
            Text(card.orientationName)
              .font(.caption2.bold())
              .foregroundStyle(card.isReversed ? ArcanaTheme.violet : .secondary)
          } else if cards.prefix(index).allSatisfy({ revealedIDs.contains($0.id) }) {
            Label("Reveal", systemImage: "hand.tap")
              .font(.caption2).foregroundStyle(.secondary)
          }
        }
        .frame(width: 132)
      }
    }
    .fixedSize(horizontal: true, vertical: false)
    .frame(maxWidth: .infinity, alignment: .center)
  }
}

struct OracleReadingView: View {
  let cards: [DrawnCard]
  let mood: Mood?
  let oracle: any OracleInterpreting
  let save: (String, String) -> Bool
  @State private var saved = false
  @State private var personalNotes = ""
  @State private var reading = ""
  @State private var isLoading = true
  @State private var presentedError: ArcanaPresentedError?

  init(
    cards: [DrawnCard], mood: Mood?, oracle: any OracleInterpreting = LocalOracleService(),
    save: @escaping (String, String) -> Bool
  ) {
    self.cards = cards
    self.mood = mood
    self.oracle = oracle
    self.save = save
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Label("THE ORACLE", systemImage: "sparkles").font(.caption.weight(.bold)).tracking(2)
        .foregroundStyle(ArcanaTheme.gold)
      if isLoading {
        ProgressView("Gathering the reading…")
          .frame(maxWidth: .infinity, alignment: .leading)
      } else {
        Text(reading).font(.system(size: 17, design: .serif)).lineSpacing(5)
      }
      VStack(alignment: .leading, spacing: 8) {
        Text("YOUR REFLECTION").font(.caption.bold()).tracking(2).foregroundStyle(ArcanaTheme.gold)
        TextEditor(text: $personalNotes)
          .frame(minHeight: 100)
          .padding(10)
          .scrollContentBackground(.hidden)
          .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 14))
          .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.1)))
          .accessibilityLabel("Personal reflection notes")
      }
      Button(saved ? "Saved to your Book" : "Save reading & notes") {
        if save(reading, personalNotes.trimmingCharacters(in: .whitespacesAndNewlines)) {
          saved = true
        }
      }
      .buttonStyle(ArcanaPrimaryButtonStyle()).disabled(saved || reading.isEmpty || isLoading)
    }
    .glassPanel()
    .task(id: cards) {
      await loadReading()
    }
    .alert(item: $presentedError) { error in
      Alert(
        title: Text(error.title), message: Text(error.message), dismissButton: .default(Text("OK")))
    }
  }

  @MainActor
  private func loadReading() async {
    isLoading = true
    let context = OracleContext(draws: cards, mood: mood, recentReflectionSummaries: [])
    do {
      reading = try await oracle.interpretation(for: context)
    } catch {
      do {
        reading = try await LocalOracleService().interpretation(for: context)
        presentedError = ArcanaPresentedError(
          title: "Using Local Interpretation",
          message:
            "The selected Oracle service was unavailable, so Arcana created this reading privately on your device."
        )
      } catch {
        reading = ""
        presentedError = ArcanaPresentedError(
          title: "Reading Unavailable",
          message: "Arcana could not create this interpretation. Please try again.")
      }
    }
    isLoading = false
  }
}
