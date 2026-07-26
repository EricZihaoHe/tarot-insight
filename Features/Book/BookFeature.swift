import ArcanaCore
import Charts
import Foundation
import SwiftData
import SwiftUI

struct BookView: View {
  @Environment(\.modelContext) private var context
  @Query(sort: \ReflectionEntry.date, order: .reverse) private var entries: [ReflectionEntry]
  @Query(sort: \DailyCheckIn.date) private var checkIns: [DailyCheckIn]
  @AppStorage("seekerName") private var seekerName = ""
  @State private var search = ""
  @State private var selectedEntry: ReflectionEntry?
  @State private var pdfDocument = ReflectionPDFDocument(data: Data())
  @State private var exportingPDF = false
  @State private var presentedError: ArcanaPresentedError?

  private var filteredEntries: [ReflectionEntry] {
    guard !search.isEmpty else { return entries }
    return entries.filter {
      $0.cardNames.joined(separator: " ").localizedCaseInsensitiveContains(search)
        || $0.notes.localizedCaseInsensitiveContains(search)
        || $0.interpretation.localizedCaseInsensitiveContains(search)
    }
  }

  var body: some View {
    ScrollView {
      VStack(spacing: 18) {
        if !checkIns.isEmpty {
          Chart(checkIns) { item in
            LineMark(
              x: .value("Day", item.date),
              y: .value("Mood", Mood(rawValue: item.moodRaw)?.score ?? 0)
            ).foregroundStyle(ArcanaTheme.gold).interpolationMethod(.catmullRom)
            PointMark(
              x: .value("Day", item.date),
              y: .value("Mood", Mood(rawValue: item.moodRaw)?.score ?? 0)
            ).foregroundStyle(ArcanaTheme.violet)
          }
          .frame(height: 180).glassPanel()
        }
        if entries.isEmpty {
          ContentUnavailableView(
            "Your pages are waiting", systemImage: "book.closed",
            description: Text("Saved readings and your personal notes will gather here."))
        } else if filteredEntries.isEmpty {
          ContentUnavailableView.search(text: search)
        }
        ForEach(filteredEntries) { entry in
          Button {
            selectedEntry = entry
          } label: {
            VStack(alignment: .leading, spacing: 10) {
              HStack {
                Text(entry.date.formatted(date: .long, time: .omitted)).font(.caption)
                  .foregroundStyle(ArcanaTheme.gold)
                Spacer()
                Image(systemName: "square.and.pencil").foregroundStyle(.secondary)
              }
              Text(entry.cardNames.joined(separator: " · ")).font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
              Text(entry.interpretation).lineLimit(4).foregroundStyle(.secondary)
              if !entry.notes.isEmpty {
                Label(entry.notes, systemImage: "quote.bubble").font(.subheadline).lineLimit(2)
                  .foregroundStyle(.white.opacity(0.82))
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassPanel()
          }
          .buttonStyle(ArcanaPlainButtonStyle())
        }
      }.padding(20)
    }
    .navigationTitle("Book of Reflections")
    .searchable(text: $search, prompt: "Search cards or notes")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button {
          pdfDocument = ReflectionPDFDocument(
            data: ReflectionPDFBuilder.make(entries: filteredEntries, seekerName: seekerName))
          exportingPDF = true
        } label: {
          Label("Export PDF", systemImage: "doc.richtext")
        }
        .disabled(filteredEntries.isEmpty)
      }
    }
    .sheet(item: $selectedEntry) { ReflectionEditorView(entry: $0) }
    .fileExporter(
      isPresented: $exportingPDF, document: pdfDocument, contentType: .pdf,
      defaultFilename: "Arcana Reflections"
    ) { result in
      if case .failure = result {
        presentedError = ArcanaPresentedError(
          title: "Export Failed",
          message:
            "Arcana could not save the PDF to the selected location. Please choose another location and try again."
        )
      }
    }
    .alert(item: $presentedError) { error in
      Alert(
        title: Text(error.title), message: Text(error.message), dismissButton: .default(Text("OK")))
    }
  }
}

struct ReflectionEditorView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  @Bindable var entry: ReflectionEntry
  @State private var presentedError: ArcanaPresentedError?

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text(entry.cardNames.joined(separator: " · ")).font(
            .system(size: 30, weight: .semibold, design: .serif))
          Text(entry.date.formatted(date: .long, time: .shortened)).foregroundStyle(
            ArcanaTheme.gold)
          DetailSection("Oracle Reading", entry.interpretation)
          VStack(alignment: .leading, spacing: 10) {
            Text("YOUR NOTES").font(.caption.bold()).tracking(2).foregroundStyle(ArcanaTheme.gold)
            TextEditor(text: $entry.notes)
              .frame(minHeight: 220)
              .padding(12)
              .scrollContentBackground(.hidden)
              .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 16))
          }
          .glassPanel()
        }.padding(20)
      }
      .navigationTitle("Edit Reflection")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") {
            context.rollback()
            dismiss()
          }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            do {
              try context.save()
              dismiss()
            } catch {
              presentedError = ArcanaPresentedError(
                title: "Changes Not Saved",
                message: "Arcana could not save this reflection. Please try again.")
            }
          }
        }
      }
      .alert(item: $presentedError) { error in
        Alert(
          title: Text(error.title), message: Text(error.message),
          dismissButton: .default(Text("OK")))
      }
    }
  }
}
