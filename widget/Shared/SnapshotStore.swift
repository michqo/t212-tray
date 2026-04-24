import Foundation

/// Manages period-baseline snapshots and the selected-period preference.
///
/// - `selectedPeriod` is stored in the **Keychain** (shared access group),
///   so both the companion app and the widget extension can read and write it
///   without needing an App Group container.
///
/// - Snapshots (period baselines) are stored in a JSON file inside the widget
///   extension's own Application Support directory. Only the widget reads and
///   writes them; the companion app has no need to access them.
///
/// Snapshot logic:
///   `updateAndComputeProfits(totalValue:unrealizedProfitLoss:now:)` is the
///   single atomic entry point called on every widget refresh. It:
///     1. Loads existing snapshots from disk.
///     2. For each period: if the calendar key has changed (or no snapshot
///        exists), records the current value as the new baseline and returns
///        nil for that period's profit (no prior data to compare against).
///        If the period is unchanged, computes currentValue − baseline.
///     3. Persists updated snapshots to disk atomically.
///     4. Returns a dictionary of profit values keyed by Period.
///   All-time profit is always the live unrealizedProfitLoss; no snapshot needed.
enum SnapshotStore {

    // MARK: - Selected period (Keychain-backed, shared between targets)

    private static let periodPreferenceKey = "selectedPeriod"

    static var selectedPeriod: Period {
        get {
            guard let raw = KeychainHelper.readPreference(key: periodPreferenceKey),
                  let period = Period(rawValue: raw) else { return .weekly }
            return period
        }
        set {
            KeychainHelper.savePreference(key: periodPreferenceKey, value: newValue.rawValue)
        }
    }

    // MARK: - Snapshot model

    private struct Snapshot: Codable {
        /// The calendar-period key when this baseline was captured
        /// (e.g. "2026-04-24" for daily, "2026-W17" for weekly).
        let periodKey: String
        /// Portfolio total value at the start of the period.
        let baselineValue: Double
        /// When the baseline was captured.
        let capturedAt: Date
    }

    /// URL of the JSON file where snapshots are persisted.
    /// Reassignable so unit tests can inject a temporary directory path.
    static var snapshotsFileURL: URL = {
        let support = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first!
        let dir = support.appendingPathComponent(
            "com.michqo.t212.companion.widget", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("snapshots.json")
    }()

    // MARK: - Storage helpers

    private typealias SnapshotDict = [String: Snapshot]  // keyed by Period.rawValue

    private static func loadAll() -> SnapshotDict {
        guard let data = try? Data(contentsOf: snapshotsFileURL),
              let dict = try? JSONDecoder().decode(SnapshotDict.self, from: data)
        else { return [:] }
        return dict
    }

    private static func saveAll(_ dict: SnapshotDict) {
        guard let data = try? JSONEncoder().encode(dict) else { return }
        try? data.write(to: snapshotsFileURL, options: .atomic)
    }

    // MARK: - Public API

    /// Atomically updates baselines for any period that has rolled over (or has
    /// never been seen), then computes and returns profits for all periods.
    ///
    /// - Parameters:
    ///   - totalValue: Current portfolio total value from the API.
    ///   - unrealizedProfitLoss: All-time unrealized P&L from the API.
    ///   - now: The current date (injectable for testing; defaults to `Date()`).
    ///
    /// - Returns: A `[Period: Double?]` dictionary where:
    ///   - `.some(Double)` — computed profit (`currentValue − baseline`) for a
    ///     period whose baseline already existed before this call.
    ///   - `.none` — baseline was **just created** in this call (first ever
    ///     reading, or first reading after a period rollover). The widget
    ///     should show a placeholder rather than a misleading zero.
    ///   - `.allTime` always returns the live `unrealizedProfitLoss`.
    static func updateAndComputeProfits(
        totalValue: Double,
        unrealizedProfitLoss: Double,
        now: Date = Date()
    ) -> [Period: Double?] {
        var snapshots = loadAll()
        var profits: [Period: Double?] = [:]

        for period in Period.allCases {
            if period == .allTime {
                profits[period] = unrealizedProfitLoss
                continue
            }

            let currentKey = period.calendarKey(for: now)

            if let existing = snapshots[period.rawValue],
               existing.periodKey == currentKey {
                // Pre-existing baseline still valid — compute profit.
                profits[period] = totalValue - existing.baselineValue
            } else {
                // New period or first run — record baseline; profit is unknown.
                snapshots[period.rawValue] = Snapshot(
                    periodKey: currentKey,
                    baselineValue: totalValue,
                    capturedAt: now
                )
                profits[period] = nil
            }
        }

        saveAll(snapshots)
        return profits
    }
}
