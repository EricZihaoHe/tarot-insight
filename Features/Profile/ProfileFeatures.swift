import ArcanaCore
import SwiftData
import SwiftUI

struct ConstellationView: View {
  @EnvironmentObject private var store: ArcanaStore
  @State private var search = ""
  @State private var filter: Suit?
  @State private var selectedCard: TarotCard?
  private var cards: [TarotCard] {
    TarotDeck.all.filter {
      (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search))
        && (filter == nil || $0.suit == filter)
    }
  }
  var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        HStack(spacing: 16) {
          ZStack {
            Circle().stroke(ArcanaTheme.gold.opacity(0.25), lineWidth: 7)
            Circle()
              .trim(from: 0, to: CGFloat(store.discovered.count) / CGFloat(TarotDeck.all.count))
              .stroke(ArcanaTheme.gold, style: StrokeStyle(lineWidth: 7, lineCap: .round))
              .rotationEffect(.degrees(-90))
            Image(systemName: "sparkles").foregroundStyle(ArcanaTheme.gold)
          }
          .frame(width: 72, height: 72)
          VStack(alignment: .leading, spacing: 4) {
            Text("\(store.discovered.count) / \(TarotDeck.all.count) Discovered")
              .font(.title2.bold())
            Text("Every card you explore adds another light to your constellation.")
              .foregroundStyle(.secondary)
          }
          Spacer()
        }
        .glassPanel()

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 15)], spacing: 18) {
          ForEach(cards) { card in
            Button {
              store.markDiscovered(card)
              selectedCard = card
            } label: {
              VStack(spacing: 9) {
                TarotCardView(card: card)
                  .frame(height: 225)
                  .saturation(store.isDiscovered(card) ? 1 : 0.28)
                  .opacity(store.isDiscovered(card) ? 1 : 0.72)
                  .overlay(alignment: .topTrailing) {
                    Image(
                      systemName: store.isFavorite(card)
                        ? "star.fill" : store.isDiscovered(card) ? "sparkle" : "lock.fill"
                    )
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(
                      store.isFavorite(card) ? ArcanaTheme.gold : .white.opacity(0.8)
                    )
                    .padding(8)
                    .background(.black.opacity(0.62), in: Circle())
                    .padding(7)
                  }
                Text(card.name)
                  .font(.subheadline.weight(.medium))
                  .foregroundStyle(store.isDiscovered(card) ? .primary : .secondary)
                  .lineLimit(1)
              }
            }
            .buttonStyle(ArcanaPlainButtonStyle())
            .accessibilityHint("Opens this card's meaning and symbolism")
          }
        }
      }
      .padding(20)
    }
    .navigationTitle("Your Constellation")
    .searchable(text: $search, prompt: "Search the Arcana")
    .toolbar {
      Menu {
        Button("All") { filter = nil }
        ForEach(Suit.allCases, id: \.self) { suit in
          Button(suit.rawValue) { filter = suit }
        }
      } label: {
        Image(systemName: "line.3.horizontal.decrease.circle")
      }
    }
    .sheet(item: $selectedCard) { card in
      CardDetailView(card: card)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
  }
}

struct SeekerView: View {
  @Query private var entries: [ReflectionEntry]
  @EnvironmentObject private var store: ArcanaStore
  var body: some View {
    ScrollView {
      VStack(spacing: 22) {
        Image(systemName: "moon.stars.fill").font(.system(size: 52)).foregroundStyle(
          ArcanaTheme.gold
        ).padding(24).background(.ultraThinMaterial, in: Circle())
        Text("The Seeker").font(.system(size: 34, weight: .semibold, design: .serif))
        Text("A private practice of attention, curiosity, and compassionate self-reflection.")
          .multilineTextAlignment(.center).foregroundStyle(.secondary)
        HStack {
          Stat(value: "\(entries.count)", label: "Reflections")
          Stat(value: "\(store.favorites.count)", label: "Stars")
          Stat(value: "78", label: "Cards")
        }.glassPanel()
        NavigationLink {
          ConstellationView()
        } label: {
          Label("Explore the Arcana Library", systemImage: "books.vertical").frame(
            maxWidth: .infinity)
        }.buttonStyle(ArcanaPrimaryButtonStyle())
        Text(
          "Arcana is a reflective companion, not a source of medical, mental-health, financial, or life-critical advice."
        ).font(.footnote).foregroundStyle(.tertiary).multilineTextAlignment(.center)
      }.padding(24)
    }.navigationTitle("Seeker")
  }
}
