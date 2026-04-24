import Foundation

/// The time period over which profit/loss is measured in the widget.
enum Period: String, CaseIterable, Codable {
    case daily   = "daily"
    case weekly  = "weekly"
    case monthly = "monthly"
    case yearly  = "yearly"
    case allTime = "allTime"

    var label: String {
        switch self {
        case .daily:   return "Daily"
        case .weekly:  return "Weekly"
        case .monthly: return "Monthly"
        case .yearly:  return "Yearly"
        case .allTime: return "All-time"
        }
    }

    var shortLabel: String {
        switch self {
        case .daily:   return "Day"
        case .weekly:  return "Week"
        case .monthly: return "Month"
        case .yearly:  return "Year"
        case .allTime: return "Max"
        }
    }

    /// A string key that identifies the current calendar period for this case.
    /// When the key changes, the stored snapshot is stale and a new baseline is
    /// captured automatically by SnapshotStore.
    func calendarKey(for date: Date = Date(), calendar: Calendar = .current) -> String {
        switch self {
        case .daily:
            // "2026-04-24"
            let c = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = c.year, let month = c.month, let day = c.day else {
                return "unknown-daily"
            }
            return String(format: "%04d-%02d-%02d", year, month, day)
        case .weekly:
            // "2026-W17"  (ISO week number; yearForWeekOfYear can differ from calendar year)
            var iso = Calendar(identifier: .iso8601)
            iso.locale = Locale(identifier: "en_US_POSIX")
            let c = iso.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
            guard let year = c.yearForWeekOfYear, let week = c.weekOfYear else {
                return "unknown-weekly"
            }
            return String(format: "%04d-W%02d", year, week)
        case .monthly:
            // "2026-04"
            let c = calendar.dateComponents([.year, .month], from: date)
            guard let year = c.year, let month = c.month else {
                return "unknown-monthly"
            }
            return String(format: "%04d-%02d", year, month)
        case .yearly:
            // "2026"
            let c = calendar.dateComponents([.year], from: date)
            guard let year = c.year else {
                return "unknown-yearly"
            }
            return String(format: "%04d", year)
        case .allTime:
            // All-time never rolls over — fixed key.
            return "all-time"
        }
    }
}
