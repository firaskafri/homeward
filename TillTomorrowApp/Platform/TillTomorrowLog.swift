import Foundation
import OSLog

enum TillTomorrowLog {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "TillTomorrow"

    static let lifecycle = Logger(
        subsystem: subsystem,
        category: "lifecycle"
    )
    static let persistence = Logger(
        subsystem: subsystem,
        category: "persistence"
    )
}
