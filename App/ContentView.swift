import ArcanaCore
import Combine
import Foundation
import SwiftUI

@MainActor
final class ArcanaStore: ObservableObject {
  @Published var mood: Mood?
  @Published var favorites = Set(UserDefaults.standard.stringArray(forKey: "favorites") ?? [])
  @Published var discovered = Set(
    UserDefaults.standard.stringArray(forKey: "discoveredCards") ?? [])
  @Published var selectedTab = 0

  func toggleFavorite(_ card: TarotCard) {
    favorites.formSymmetricDifference([card.id])
    UserDefaults.standard.set(Array(favorites), forKey: "favorites")
  }

  func isFavorite(_ card: TarotCard) -> Bool {
    favorites.contains(card.id)
  }

  func markDiscovered(_ card: TarotCard) {
    guard discovered.insert(card.id).inserted else { return }
    UserDefaults.standard.set(Array(discovered), forKey: "discoveredCards")
  }

  func isDiscovered(_ card: TarotCard) -> Bool {
    discovered.contains(card.id)
  }
}

struct ContentView: View {
  @StateObject private var store = ArcanaStore()
  @StateObject private var soundscape = SoundscapeManager()
  @State private var hasEnteredArcana = false
  @State private var showAudioControls = false
  @State private var startupError: ArcanaPresentedError?
  @Environment(\.scenePhase) private var scenePhase

  init(startupWarning: String? = nil) {
    _startupError = State(
      initialValue: startupWarning.map {
        ArcanaPresentedError(title: "Temporary Storage", message: $0)
      })
  }

  var body: some View {
    ZStack {
      MysticBackground().ignoresSafeArea()

      if hasEnteredArcana {
        appTabs
          .tint(ArcanaTheme.gold)
          .transition(.opacity.combined(with: .scale(scale: 1.02)))
          .overlay(alignment: .topTrailing) { soundButton }
      } else {
        WelcomeView {
          withAnimation(.easeInOut(duration: 0.9)) {
            hasEnteredArcana = true
          }
        }
        .transition(.opacity)
      }
    }
    .environmentObject(store)
    .environmentObject(soundscape)
    .preferredColorScheme(.dark)
    .buttonStyle(ArcanaPressableButtonStyle())
    .onAppear { soundscape.prepare() }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active { soundscape.prepare() }
    }
    .alert(item: $startupError) { error in
      Alert(
        title: Text(error.title),
        message: Text(error.message),
        dismissButton: .default(Text("OK"))
      )
    }
  }

  private var appTabs: some View {
    TabView(selection: $store.selectedTab) {
      tab("Sanctuary", icon: "moon.stars", tag: 0) { SanctuaryView() }
        .accessibilityIdentifier("sanctuaryTab")
      tab("Draw", icon: "rectangle.stack", tag: 1) { DrawView() }
      tab("Book", icon: "book.closed", tag: 2) { BookView() }
      tab("Constellation", icon: "sparkles", tag: 3) { ConstellationView() }
      tab("Seeker", icon: "person.crop.circle", tag: 4) { SeekerView() }
      tab("Settings", icon: "gearshape", tag: 5) { SettingsView() }
    }
  }

  private func tab<Content: View>(
    _ title: String,
    icon: String,
    tag: Int,
    @ViewBuilder content: () -> Content
  ) -> some View {
    NavigationStack { content() }
      .tabItem { Label(title, systemImage: icon) }
      .tag(tag)
  }

  private var soundButton: some View {
    Button {
      soundscape.play(.tap)
      showAudioControls.toggle()
    } label: {
      Image(systemName: soundscape.isMusicEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(soundscape.isMusicEnabled ? ArcanaTheme.gold : .secondary)
        .frame(width: 42, height: 42)
        .background(.ultraThinMaterial, in: Circle())
        .overlay(Circle().stroke(.white.opacity(0.12)))
    }
    .padding(.top, 8)
    .padding(.trailing, 18)
    .popover(isPresented: $showAudioControls, arrowEdge: .top) {
      AudioControlsView()
        .frame(width: 320)
        .padding(20)
    }
    .accessibilityLabel("Sound controls")
  }
}
