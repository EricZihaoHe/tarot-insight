import AVFoundation
import Combine
import Foundation

enum ArcanaSoundEffect {
  case shuffle
  case draw
  case flip
  case tap
}

@MainActor
final class SoundscapeManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
  @Published var isMusicEnabled: Bool {
    didSet {
      UserDefaults.standard.set(isMusicEnabled, forKey: "musicEnabled")
      isMusicEnabled ? startAmbient() : musicPlayer?.pause()
    }
  }
  @Published var musicVolume: Double {
    didSet {
      UserDefaults.standard.set(musicVolume, forKey: "musicVolume")
      musicPlayer?.volume = Float(musicVolume)
    }
  }
  @Published var effectsVolume: Double {
    didSet { UserDefaults.standard.set(effectsVolume, forKey: "effectsVolume") }
  }
  @Published private(set) var currentTrackTitle = "Rain (Intro)"

  private let engine = AVAudioEngine()
  private let effectPlayer = AVAudioPlayerNode()
  private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
  private var musicPlayer: AVAudioPlayer?
  private var trackIndex = 0
  private var recoveryTask: Task<Void, Never>?
  private let tracks: [(resource: String, ext: String, title: String)] = [
    ("ambient_rain", "m4a", "Rain (Intro)"),
    ("ambient_nah", "m4a", "Nah (Outro)"),
    ("ambient_nanjing", "mp3", "You Left Nanjing"),
  ]

  override init() {
    let defaults = UserDefaults.standard
    isMusicEnabled = defaults.object(forKey: "musicEnabled") as? Bool ?? true
    musicVolume = defaults.object(forKey: "musicVolume") as? Double ?? 0.24
    effectsVolume = defaults.object(forKey: "effectsVolume") as? Double ?? 0.7

    super.init()
    engine.attach(effectPlayer)
    engine.connect(effectPlayer, to: engine.mainMixerNode, format: format)
    installAudioObservers()
  }

  deinit {
    recoveryTask?.cancel()
    NotificationCenter.default.removeObserver(self)
  }

  func prepare() {
    do {
      try activateAudioSessionAndEngine()
      recoveryTask?.cancel()
      if isMusicEnabled { startAmbient() }
    } catch {
      scheduleRecovery()
    }
  }

  func play(_ effect: ArcanaSoundEffect) {
    guard effectsVolume > 0 else { return }
    if !engine.isRunning { prepare() }
    guard engine.isRunning else { return }
    guard let buffer = makeEffectBuffer(effect) else { return }
    effectPlayer.stop()
    effectPlayer.volume = Float(effectsVolume)
    effectPlayer.scheduleBuffer(buffer)
    effectPlayer.play()
  }

  private func startAmbient() {
    guard isMusicEnabled else { return }
    if !engine.isRunning {
      do {
        try activateAudioSessionAndEngine()
      } catch {
        scheduleRecovery()
        return
      }
    }
    if let musicPlayer {
      musicPlayer.volume = Float(musicVolume)
      if !musicPlayer.play() {
        self.musicPlayer = nil
        playCurrentTrack()
      }
    } else {
      playCurrentTrack()
    }
  }

  private func playCurrentTrack(attemptsRemaining: Int? = nil) {
    let attemptsRemaining = attemptsRemaining ?? tracks.count
    guard attemptsRemaining > 0 else {
      scheduleRecovery()
      return
    }
    guard tracks.indices.contains(trackIndex),
      let url = trackURL(for: tracks[trackIndex])
    else {
      advanceTrack(attemptsRemaining: attemptsRemaining - 1)
      return
    }
    do {
      let player = try AVAudioPlayer(contentsOf: url)
      player.delegate = self
      player.volume = Float(musicVolume)
      player.numberOfLoops = 0
      player.prepareToPlay()
      musicPlayer = player
      currentTrackTitle = tracks[trackIndex].title
      if isMusicEnabled, !player.play() {
        musicPlayer = nil
        advanceTrack(attemptsRemaining: attemptsRemaining - 1)
      }
    } catch {
      advanceTrack(attemptsRemaining: attemptsRemaining - 1)
    }
  }

  private func trackURL(for track: (resource: String, ext: String, title: String)) -> URL? {
    let filename = "\(track.resource).\(track.ext)"
    let candidates = [
      Bundle.main.url(forResource: track.resource, withExtension: track.ext),
      Bundle.main.url(forResource: track.resource, withExtension: track.ext, subdirectory: "Audio"),
      Bundle.main.resourceURL?.appendingPathComponent(filename),
      Bundle.main.resourceURL?.appendingPathComponent("Audio/\(filename)"),
    ].compactMap { $0 }

    if let existing = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) {
      return existing
    }

    guard let resourceURL = Bundle.main.resourceURL,
      let enumerator = FileManager.default.enumerator(
        at: resourceURL, includingPropertiesForKeys: nil)
    else {
      return nil
    }
    return enumerator.compactMap { $0 as? URL }.first { $0.lastPathComponent == filename }
  }

  private func advanceTrack(attemptsRemaining: Int? = nil) {
    trackIndex = (trackIndex + 1) % tracks.count
    musicPlayer = nil
    playCurrentTrack(attemptsRemaining: attemptsRemaining)
  }

  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    Task { @MainActor [weak self] in self?.advanceTrack() }
  }

  nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
    Task { @MainActor [weak self] in self?.advanceTrack() }
  }

  private func activateAudioSessionAndEngine() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
    try session.setActive(true)
    if !engine.isRunning {
      engine.prepare()
      try engine.start()
    }
  }

  private func scheduleRecovery() {
    guard recoveryTask == nil || recoveryTask?.isCancelled == true else { return }
    recoveryTask = Task { @MainActor [weak self] in
      try? await Task.sleep(for: .milliseconds(500))
      guard !Task.isCancelled, let self else { return }
      self.recoveryTask = nil
      do {
        try self.activateAudioSessionAndEngine()
        if self.isMusicEnabled { self.startAmbient() }
      } catch {
        // A later foreground, route-change, or media-reset event retries safely.
      }
    }
  }

  private func installAudioObservers() {
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(handleInterruption(_:)),
      name: AVAudioSession.interruptionNotification, object: nil)
    center.addObserver(
      self, selector: #selector(handleRouteChange), name: AVAudioSession.routeChangeNotification,
      object: nil)
    center.addObserver(
      self, selector: #selector(handleMediaServicesReset),
      name: AVAudioSession.mediaServicesWereResetNotification, object: nil)
  }

  @objc nonisolated private func handleInterruption(_ notification: Notification) {
    let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
    let rawOptions = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt
    Task { @MainActor [weak self] in
      guard let self, let rawType, let type = AVAudioSession.InterruptionType(rawValue: rawType)
      else { return }
      switch type {
      case .began:
        self.musicPlayer?.pause()
        self.effectPlayer.pause()
      case .ended:
        let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions ?? 0)
        if options.contains(.shouldResume) || self.isMusicEnabled {
          self.prepare()
        }
      @unknown default:
        break
      }
    }
  }

  @objc nonisolated private func handleRouteChange() {
    Task { @MainActor [weak self] in self?.prepare() }
  }

  @objc nonisolated private func handleMediaServicesReset() {
    Task { @MainActor [weak self] in
      guard let self else { return }
      self.engine.stop()
      self.engine.reset()
      self.musicPlayer = nil
      self.prepare()
    }
  }

  private func makeEffectBuffer(_ effect: ArcanaSoundEffect) -> AVAudioPCMBuffer? {
    let duration: Double
    switch effect {
    case .shuffle: duration = 0.62
    case .draw: duration = 0.7
    case .flip: duration = 0.34
    case .tap: duration = 0.12
    }
    let frames = AVAudioFrameCount(format.sampleRate * duration)
    guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
      return nil
    }
    buffer.frameLength = frames

    for channel in 0..<Int(format.channelCount) {
      guard let samples = buffer.floatChannelData?[channel] else { continue }
      for frame in 0..<Int(frames) {
        let t = Double(frame) / format.sampleRate
        let progress = t / duration
        let envelope = sin(.pi * min(1, progress)) * exp(-progress * 1.8)
        let value: Double
        switch effect {
        case .shuffle:
          value =
            (sin(2 * .pi * (150 + 520 * progress) * t) + sin(2 * .pi * 83 * t) * 0.4) * envelope
        case .draw:
          value =
            (sin(2 * .pi * 440 * t) + sin(2 * .pi * 660 * t) * 0.55 + sin(2 * .pi * 990 * t) * 0.24)
            * envelope
        case .flip:
          value = sin(2 * .pi * (760 - 360 * progress) * t) * envelope
        case .tap:
          value = sin(2 * .pi * 620 * t) * exp(-progress * 8)
        }
        samples[frame] = Float(value * 0.16)
      }
    }
    return buffer
  }
}
