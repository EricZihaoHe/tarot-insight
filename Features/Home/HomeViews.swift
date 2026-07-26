import ArcanaCore
import SwiftData
import SwiftUI

struct WelcomeView: View {
  let begin: () -> Void
  @State private var glow = false

  var body: some View {
    GeometryReader { proxy in
      ZStack {
        ForEach(0..<34, id: \.self) { index in
          Circle()
            .fill(index.isMultiple(of: 5) ? ArcanaTheme.gold : .white)
            .frame(
              width: index.isMultiple(of: 5) ? 3 : 1.5, height: index.isMultiple(of: 5) ? 3 : 1.5
            )
            .opacity(glow ? 0.85 : 0.28)
            .position(
              x: CGFloat((index * 83) % 101) / 100 * proxy.size.width,
              y: CGFloat((index * 47) % 97) / 100 * proxy.size.height
            )
            .animation(
              .easeInOut(duration: 2.2 + Double(index % 4)).repeatForever(autoreverses: true).delay(
                Double(index) * 0.04), value: glow)
        }

        VStack(spacing: 30) {
          ZStack {
            Circle()
              .stroke(ArcanaTheme.gold.opacity(0.18), lineWidth: 1)
              .frame(width: 250, height: 250)
              .scaleEffect(glow ? 1.08 : 0.92)
            Circle()
              .stroke(ArcanaTheme.gold.opacity(0.5), lineWidth: 1)
              .frame(width: 190, height: 190)
              .rotationEffect(.degrees(glow ? 360 : 0))
            Image(systemName: "moon.stars.fill")
              .font(.system(size: 70, weight: .ultraLight))
              .foregroundStyle(ArcanaTheme.gold)
              .shadow(color: ArcanaTheme.gold.opacity(0.7), radius: 24)
          }

          VStack(spacing: 14) {
            Text("ARCANA")
              .font(.system(size: 16, weight: .semibold, design: .serif))
              .tracking(8)
              .foregroundStyle(ArcanaTheme.gold)
            Text("Begin Your Tarot Journey")
              .font(.system(size: 44, weight: .semibold, design: .serif))
              .multilineTextAlignment(.center)
            Text(
              "The cards do not predict your future.\nThey help you notice the quiet light within."
            )
            .font(.system(size: 19, design: .serif))
            .foregroundStyle(.white.opacity(0.68))
            .multilineTextAlignment(.center)
            .lineSpacing(7)
          }

          Button(action: begin) {
            HStack(spacing: 12) {
              Text("Enter the Sanctuary")
              Image(systemName: "sparkles")
            }
            .font(.system(size: 19, weight: .semibold, design: .serif))
            .frame(minWidth: 210)
          }
          .buttonStyle(ArcanaPrimaryButtonStyle())
          .accessibilityIdentifier("beginArcanaJourney")
        }
        .padding(50)
        .scaleEffect(1.2)
        .offset(y: -proxy.size.height * 0.10)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .onAppear { glow = true }
  }
}

struct SanctuaryView: View {
  @EnvironmentObject private var store: ArcanaStore
  @EnvironmentObject private var soundscape: SoundscapeManager
  @Environment(\.modelContext) private var context
  @Query(sort: \DailyCheckIn.date, order: .reverse) private var checkIns: [DailyCheckIn]
  private let daily = TarotDeck.dailyDraw()
  @State private var showMessage = false
  @State private var dailyRevealed = false
  @State private var presentedError: ArcanaPresentedError?
  @AppStorage("seekerName") private var seekerName = ""
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 28) {
        VStack(alignment: .leading, spacing: 7) {
          Text(greeting).font(.system(size: 36, weight: .semibold, design: .serif))
          Text("A quiet place to notice what is already here.").foregroundStyle(.secondary)
        }
        VStack(alignment: .leading, spacing: 15) {
          Text("How does your heart feel today?").font(.title3.weight(.semibold))
          LazyVGrid(columns: [GridItem(.adaptive(minimum: 105))], spacing: 10) {
            ForEach(Mood.allCases) { mood in
              Button {
                save(mood)
              } label: {
                Label(mood.rawValue, systemImage: mood.symbol).frame(maxWidth: .infinity).padding(
                  .vertical, 12)
              }
              .buttonStyle(ArcanaChipStyle(selected: store.mood == mood))
            }
          }
        }.glassPanel()
        VStack(spacing: 18) {
          Text("TODAY'S CARD").tracking(3).font(.caption.weight(.semibold)).foregroundStyle(
            ArcanaTheme.gold)
          RitualCardView(draw: daily, isRevealed: dailyRevealed) {
            dailyRevealed = true
            store.markDiscovered(daily.card)
            soundscape.play(.flip)
          }
          .frame(width: 210, height: 330)
          Text(dailyRevealed ? daily.card.name : "Tap to reveal")
            .font(.system(size: 30, weight: .semibold, design: .serif))
          if dailyRevealed {
            Text(daily.orientationName.uppercased())
              .font(.caption.bold()).tracking(2).foregroundStyle(ArcanaTheme.gold)
            Text("“\(daily.card.whisper)”").font(.system(size: 18, design: .serif))
              .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("Explore today's meaning") { showMessage = true }.buttonStyle(
              ArcanaPrimaryButtonStyle()
            ).accessibilityIdentifier("revealDailyMessage")
          }
        }.frame(maxWidth: .infinity).glassPanel()
        Text("Cards don't predict your future. They help you understand your present.").font(
          .footnote
        ).italic().foregroundStyle(.secondary).frame(maxWidth: .infinity)
      }.padding(20).padding(.bottom, 24)
    }
    .navigationTitle("Sanctuary").navigationBarTitleDisplayMode(.inline)
    .sheet(isPresented: $showMessage) {
      CardDetailView(card: daily.card, isReversed: daily.isReversed)
    }
    .alert(item: $presentedError) { error in
      Alert(
        title: Text(error.title), message: Text(error.message), dismissButton: .default(Text("OK")))
    }
    .onAppear {
      if store.mood == nil, let raw = checkIns.first?.moodRaw { store.mood = Mood(rawValue: raw) }
    }
  }
  private var greeting: String {
    let h = Calendar.current.component(.hour, from: .now)
    let name = seekerName.trimmingCharacters(in: .whitespacesAndNewlines)
    return
      "Good \(h < 12 ? "morning" : h < 18 ? "afternoon" : "evening"), \(name.isEmpty ? "Seeker" : name)."
  }
  private func save(_ mood: Mood) {
    let previousMood = store.mood
    withAnimation { store.mood = mood }
    let key = Date.now.formatted(.iso8601.year().month().day())
    if let existing = checkIns.first(where: { $0.dayKey == key }) {
      existing.moodRaw = mood.rawValue
    } else {
      context.insert(DailyCheckIn(dayKey: key, mood: mood, dailyCardID: daily.id))
    }
    do {
      try context.save()
    } catch {
      context.rollback()
      store.mood = previousMood
      presentedError = ArcanaPresentedError(
        title: "Mood Not Saved",
        message: "Arcana could not save today's check-in. Please try again.")
    }
  }
}
