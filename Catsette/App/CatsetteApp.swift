import SwiftData
import SwiftUI

@main
struct CatsetteApp: App {
    private let container: ModelContainer = {
        do { return try ModelContainer(for: MemoryTape.self) }
        catch { preconditionFailure("Unable to initialize the local memory library: \(error)") }
    }()

    init() { try? LocalFileStore().clearStaging() }

    var body: some Scene {
        WindowGroup { TapeLibraryView().preferredColorScheme(.light) }
            .modelContainer(container)
    }
}
