import ARKit
import ArcanaCore
import RealityKit
import SwiftUI
import UIKit

struct ARTarotScreen: View {
  let returnToCalibration: () -> Void

  @EnvironmentObject private var soundscape: SoundscapeManager
  @State private var selectedDraw: DrawnCard?
  @State private var draws: [DrawnCard] = []
  @State private var revealedIDs: Set<String> = []
  @State private var spread: ARSpread = .one

  var body: some View {
    ZStack(alignment: .top) {
      ARTarotView(
        draws: $draws, revealedIDs: $revealedIDs, selectedDraw: $selectedDraw, spread: $spread
      )
      .ignoresSafeArea()

      VStack(spacing: 16) {
        HStack {
          Button(action: returnToCalibration) {
            Image(systemName: "chevron.left")
              .font(.system(size: 18, weight: .semibold))
              .frame(width: 44, height: 44)
          }
          .buttonStyle(GlassIconButtonStyle())

          Spacer()

          VStack(spacing: 3) {
            Text("AR Tarot Space")
              .font(.system(size: 22, weight: .semibold, design: .serif))
            Text("Place real cards in your space")
              .font(.system(size: 14, design: .serif))
              .foregroundStyle(.white.opacity(0.72))
          }

          Spacer()

          Button {
            beginDraw()
          } label: {
            Image(systemName: "rectangle.stack.fill")
              .font(.system(size: 18, weight: .semibold))
              .frame(width: 44, height: 44)
          }
          .buttonStyle(GlassIconButtonStyle())
        }
        .padding(.horizontal, 22)

        Picker("AR spread", selection: $spread) {
          ForEach(ARSpread.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 360)
        .onChange(of: spread) { _, _ in
          draws = []
          revealedIDs = []
          selectedDraw = nil
        }

        if draws.isEmpty {
          Text("Find a surface, then tap the floating oracle or the deck button to begin.")
            .font(.system(size: 15, design: .serif))
            .foregroundStyle(.white.opacity(0.78))
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
            .overlay(
              RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        } else {
          Text(
            "Tap each card in order to reveal it. Pinch, drag, or rotate a card to arrange your space."
          )
          .font(.system(size: 15, design: .serif))
          .foregroundStyle(.white.opacity(0.78))
          .padding(.horizontal, 18).padding(.vertical, 10)
          .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
      }
      .padding(.top, 18)

      if let selectedDraw {
        TarotReadingPanel(draw: selectedDraw) {
          withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
            self.selectedDraw = nil
          }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(22)
      }
    }
    .animation(.spring(response: 0.5, dampingFraction: 0.86), value: selectedDraw)
    .onChange(of: revealedIDs) { oldValue, newValue in
      if newValue.count > oldValue.count { soundscape.play(.flip) }
    }
  }

  private func beginDraw() {
    draws = TarotDeck.all.shuffled().prefix(spread.count).map(DrawnCard.random)
    revealedIDs = []
    selectedDraw = nil
    soundscape.play(.draw)
  }
}

enum ARSpread: String, CaseIterable, Identifiable {
  case one = "One Card"
  case three = "Three Cards"
  var id: String { rawValue }
  var count: Int { self == .one ? 1 : 3 }
}

@MainActor struct ARTarotView: UIViewRepresentable {
  @Binding var draws: [DrawnCard]
  @Binding var revealedIDs: Set<String>
  @Binding var selectedDraw: DrawnCard?
  @Binding var spread: ARSpread

  func makeCoordinator() -> Coordinator {
    Coordinator(self)
  }

  func makeUIView(context: Context) -> ARView {
    let arView = ARView(frame: .zero)
    arView.automaticallyConfigureSession = false
    arView.environment.sceneUnderstanding.options = [.occlusion, .physics]
    arView.renderOptions.insert(.disableMotionBlur)

    let config = ARWorldTrackingConfiguration()
    config.planeDetection = [.horizontal, .vertical]
    config.environmentTexturing = .automatic

    if ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification) {
      config.sceneReconstruction = .meshWithClassification
    } else if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
      config.sceneReconstruction = .mesh
    }

    arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
    context.coordinator.installTarotObject(in: arView)

    let tap = UITapGestureRecognizer(
      target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
    arView.addGestureRecognizer(tap)
    return arView
  }

  func updateUIView(_ arView: ARView, context: Context) {
    context.coordinator.parent = self
    context.coordinator.renderCardsIfNeeded()
  }

  @MainActor final class Coordinator: NSObject {
    var parent: ARTarotView
    private weak var arView: ARView?
    private var tarotEntity: Entity?
    private var cardAnchor: AnchorEntity?
    private var renderSignature = ""

    init(_ parent: ARTarotView) {
      self.parent = parent
    }

    func installTarotObject(in arView: ARView) {
      self.arView = arView

      let anchor = AnchorEntity(plane: .horizontal, minimumBounds: [0.25, 0.25])
      let object = makeDivinationModel()
      object.name = "tarot-oracle"
      object.generateCollisionShapes(recursive: true)
      anchor.addChild(object)
      arView.scene.addAnchor(anchor)
      tarotEntity = object
    }

    @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
      guard let arView else { return }
      let location = recognizer.location(in: arView)

      if let entity = arView.entity(at: location) {
        if let index = cardIndex(for: entity) {
          revealCard(at: index)
          return
        }
        if entity.name == "tarot-oracle" || entity.parent?.name == "tarot-oracle" {
          beginDraw()
          return
        }
      }

      if parent.draws.isEmpty {
        beginDraw()
      }
    }

    private func beginDraw() {
      parent.draws = TarotDeck.all.shuffled().prefix(parent.spread.count).map(DrawnCard.random)
      parent.revealedIDs = []
      parent.selectedDraw = nil

      guard let tarotEntity else { return }
      var transform = tarotEntity.transform
      transform.rotation *= simd_quatf(angle: .pi / 5, axis: [0, 1, 0])
      tarotEntity.move(
        to: transform, relativeTo: tarotEntity.parent, duration: 0.55, timingFunction: .easeInOut)
    }

    private func cardIndex(for entity: Entity) -> Int? {
      var candidate: Entity? = entity
      while let current = candidate {
        if current.name.hasPrefix("ar-card-") {
          return Int(current.name.replacingOccurrences(of: "ar-card-", with: ""))
        }
        candidate = current.parent
      }
      return nil
    }

    private func revealCard(at index: Int) {
      guard parent.draws.indices.contains(index),
        parent.draws.prefix(index).allSatisfy({ parent.revealedIDs.contains($0.id) })
      else { return }
      let draw = parent.draws[index]
      if !parent.revealedIDs.contains(draw.id) {
        parent.revealedIDs.insert(draw.id)
        parent.selectedDraw = draw
        renderCardsIfNeeded(force: true)
      } else {
        parent.selectedDraw = draw
      }
    }

    func renderCardsIfNeeded(force: Bool = false) {
      guard let arView else { return }
      let signature = parent.draws.enumerated().map { index, draw in
        "\(index):\(draw.id):\(draw.isReversed):\(parent.revealedIDs.contains(draw.id))"
      }.joined(separator: "|")
      guard force || signature != renderSignature else { return }
      renderSignature = signature

      cardAnchor?.removeFromParent()
      guard !parent.draws.isEmpty else {
        cardAnchor = nil
        return
      }

      let anchor = AnchorEntity(plane: .horizontal, minimumBounds: [0.3, 0.3])
      for (index, draw) in parent.draws.enumerated() {
        let revealed = parent.revealedIDs.contains(draw.id)
        let artworkName = revealed ? draw.card.imageName : "tarot_back"
        let entity = makeCardEntity(artworkName: artworkName)
        entity.name = "ar-card-\(index)"
        let spacing: Float = parent.draws.count == 1 ? 0 : 0.14
        entity.position = [
          Float(index) * spacing - Float(parent.draws.count - 1) * spacing / 2, 0.025, 0,
        ]
        if revealed && draw.isReversed {
          entity.orientation = simd_quatf(angle: .pi, axis: [0, 1, 0])
        }
        anchor.addChild(entity)
        arView.installGestures([.translation, .rotation, .scale], for: entity)
      }
      arView.scene.addAnchor(anchor)
      cardAnchor = anchor
    }

    private func makeCardEntity(artworkName: String) -> ModelEntity {
      var material = UnlitMaterial(color: .white)
      if let image = TarotArtworkLoader.image(named: artworkName)?.cgImage,
        let texture = try? TextureResource.generate(from: image, options: .init(semantic: .color))
      {
        material.color = .init(tint: .white, texture: .init(texture))
      }
      let entity = ModelEntity(
        mesh: .generateBox(size: [0.105, 0.005, 0.17], cornerRadius: 0.006),
        materials: [material]
      )
      entity.generateCollisionShapes(recursive: true)
      return entity
    }

    private func makeDivinationModel() -> Entity {
      let root = Entity()

      let gold = SimpleMaterial(
        color: UIColor(red: 0.75, green: 0.58, blue: 0.28, alpha: 1),
        roughness: 0.34,
        isMetallic: true
      )
      let obsidian = SimpleMaterial(
        color: UIColor(red: 0.025, green: 0.020, blue: 0.035, alpha: 1),
        roughness: 0.48,
        isMetallic: false
      )
      let violet = SimpleMaterial(
        color: UIColor(red: 0.20, green: 0.16, blue: 0.34, alpha: 1),
        roughness: 0.2,
        isMetallic: true
      )

      let base = ModelEntity(
        mesh: .generateBox(size: [0.32, 0.018, 0.32], cornerRadius: 0.16), materials: [obsidian])
      base.position.y = 0.02
      root.addChild(base)

      for index in 0..<36 {
        let angle = Float(index) / 36 * .pi * 2
        let segment = ModelEntity(
          mesh: .generateBox(size: [0.018, 0.004, 0.006]), materials: [gold])
        segment.position = [sin(angle) * 0.126, 0.034, cos(angle) * 0.126]
        segment.orientation = simd_quatf(angle: angle, axis: [0, 1, 0])
        root.addChild(segment)
      }

      let inner = ModelEntity(
        mesh: .generateBox(size: [0.078, 0.006, 0.124], cornerRadius: 0.006), materials: [violet])
      inner.position.y = 0.048
      inner.name = "tarot-oracle"
      root.addChild(inner)

      for index in 0..<12 {
        let angle = Float(index) / 12 * .pi * 2
        let tick = ModelEntity(mesh: .generateBox(size: [0.006, 0.004, 0.03]), materials: [gold])
        tick.position = [sin(angle) * 0.126, 0.052, cos(angle) * 0.126]
        tick.orientation = simd_quatf(angle: angle, axis: [0, 1, 0])
        root.addChild(tick)
      }

      root.scale = [1.15, 1.15, 1.15]
      root.name = "tarot-oracle"
      return root
    }
  }
}

struct TarotReadingPanel: View {
  let draw: DrawnCard
  let dismiss: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack(alignment: .top) {
        VStack(alignment: .leading, spacing: 6) {
          Text(draw.card.name)
            .font(.system(size: 34, weight: .semibold, design: .serif))
          Text("\(draw.orientationName.uppercased()) · \(draw.card.keywordLine)")
            .font(.system(size: 15, weight: .medium, design: .serif))
            .foregroundStyle(Color(red: 0.94, green: 0.78, blue: 0.46))
        }

        Spacer()

        Button(action: dismiss) {
          Image(systemName: "xmark")
            .frame(width: 36, height: 36)
        }
        .buttonStyle(GlassIconButtonStyle())
      }

      Text(draw.activeMeaning)
        .font(.system(size: 18, design: .serif))
        .lineSpacing(6)
        .foregroundStyle(.white.opacity(0.84))

      HStack(spacing: 10) {
        Image(systemName: "moon.stars.fill")
        Text(draw.card.prompt)
          .font(.system(size: 16, design: .serif))
      }
      .foregroundStyle(.white.opacity(0.72))
      .padding(.top, 2)
    }
    .padding(24)
    .frame(maxWidth: 620)
    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    .overlay(
      RoundedRectangle(cornerRadius: 8)
        .stroke(Color(red: 0.80, green: 0.63, blue: 0.34).opacity(0.46), lineWidth: 1)
    )
    .shadow(color: .black.opacity(0.38), radius: 26, y: 14)
  }
}

struct GlassIconButtonStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(.white.opacity(0.88))
      .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
      .overlay(
        RoundedRectangle(cornerRadius: 8)
          .stroke(Color.white.opacity(configuration.isPressed ? 0.28 : 0.13), lineWidth: 1)
      )
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
      .opacity(configuration.isPressed ? 0.84 : 1)
      .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
  }
}
