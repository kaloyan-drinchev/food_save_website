import Foundation
import SwiftData

/// The single on-device database, shared by the interface and by the
/// Shortcuts action so both see the same entries.
enum Persistence {
    static let container: ModelContainer = {
        let schema = Schema([LedgerEntry.self, MerchantRule.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not open the database: \(error)")
        }
    }()
}
