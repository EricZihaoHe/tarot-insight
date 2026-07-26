//
//  ArcanaApp.swift
//  Arcana
//
//  Created by 何梓豪 on 2026/7/12.
//

import ArcanaCore
import SwiftData
import SwiftUI

@main
struct MyApp: App {
  private let sharedModelContainer: ModelContainer
  private let startupWarning: String?

  init() {
    let result = Self.makeModelContainer()
    sharedModelContainer = result.container
    startupWarning = result.warning
  }

  var body: some Scene {
    WindowGroup {
      ContentView(startupWarning: startupWarning)
    }
    .modelContainer(sharedModelContainer)
  }

  private static func makeModelContainer() -> (container: ModelContainer, warning: String?) {
    let schema = Schema([
      ReflectionEntry.self,
      DailyCheckIn.self,
    ])
    let persistentConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

    do {
      return (try ModelContainer(for: schema, configurations: [persistentConfiguration]), nil)
    } catch let persistentError {
      let temporaryConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
      do {
        let container = try ModelContainer(for: schema, configurations: [temporaryConfiguration])
        let warning =
          "Arcana could not open its local journal and is using temporary storage for this session. New reflections will not survive after the app closes. Error: \(persistentError.localizedDescription)"
        return (container, warning)
      } catch {
        fatalError("Could not create persistent or temporary ModelContainer: \(error)")
      }
    }
  }
}
