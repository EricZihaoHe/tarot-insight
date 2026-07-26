import SwiftUI

struct SettingsView: View {
  @EnvironmentObject private var soundscape: SoundscapeManager
  @AppStorage("seekerName") private var name = ""
  @AppStorage("seekerPronouns") private var pronouns = ""
  @AppStorage("seekerBirthTimestamp") private var birthTimestamp = Date.now.timeIntervalSince1970
  @AppStorage("seekerIntention") private var intention = ""

  private var birthDate: Binding<Date> {
    Binding(
      get: { Date(timeIntervalSince1970: birthTimestamp) },
      set: { birthTimestamp = $0.timeIntervalSince1970 }
    )
  }

  var body: some View {
    Form {
      Section {
        HStack(spacing: 18) {
          Image(systemName: "person.crop.circle.fill")
            .font(.system(size: 58))
            .foregroundStyle(ArcanaTheme.gold)
          VStack(alignment: .leading, spacing: 4) {
            Text(name.isEmpty ? "The Seeker" : name).font(.title2.bold())
            Text("Your details stay on this iPad.").foregroundStyle(.secondary)
          }
        }.padding(.vertical, 8)
      }

      Section("Personal Information") {
        TextField("Name or nickname", text: $name)
        TextField("Pronouns (optional)", text: $pronouns)
        DatePicker("Birthday", selection: birthDate, displayedComponents: .date)
        VStack(alignment: .leading, spacing: 8) {
          Text("Reading intention").foregroundStyle(.secondary)
          TextEditor(text: $intention).frame(minHeight: 90)
        }
      }

      Section("Soundscape") {
        Toggle("Ambient music", isOn: $soundscape.isMusicEnabled)
        LabeledContent("Now playing", value: soundscape.currentTrackTitle)
        LabeledContent("Music volume") { Slider(value: $soundscape.musicVolume, in: 0...0.65) }
        LabeledContent("Effects volume") { Slider(value: $soundscape.effectsVolume, in: 0...1) }
        Button("Preview card sound") { soundscape.play(.flip) }
      }

      Section("Experience") {
        LabeledContent("Welcome journey", value: "Every launch")
        LabeledContent("Card library", value: "78 cards")
        LabeledContent("Data storage", value: "On-device")
      }

      Section {
        Text(
          "Arcana is a reflective companion, not a source of medical, mental-health, financial, or life-critical advice."
        )
        .font(.footnote).foregroundStyle(.secondary)
      }
    }
    .navigationTitle("Settings")
  }
}

struct AudioControlsView: View {
  @EnvironmentObject private var soundscape: SoundscapeManager
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        VStack(alignment: .leading, spacing: 3) {
          Label("Background Music", systemImage: "waveform.path").font(.headline)
          Text(soundscape.currentTrackTitle).font(.caption).foregroundStyle(.secondary)
        }
        Spacer()
        Toggle("Music", isOn: $soundscape.isMusicEnabled).labelsHidden()
      }
      VStack(alignment: .leading, spacing: 8) {
        Label("Music", systemImage: "music.note")
        Slider(value: $soundscape.musicVolume, in: 0...0.65)
      }
      VStack(alignment: .leading, spacing: 8) {
        Label("Card sounds", systemImage: "sparkles")
        Slider(value: $soundscape.effectsVolume, in: 0...1)
      }
    }
  }
}

struct Stat: View {
  let value: String
  let label: String
  var body: some View {
    VStack {
      Text(value).font(.title2.weight(.semibold))
      Text(label).font(.caption).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity)
  }
}
