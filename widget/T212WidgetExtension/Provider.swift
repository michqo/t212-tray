import WidgetKit
import Foundation

/// A single point-in-time snapshot passed from the Provider to the views.
struct T212Entry: TimelineEntry {
    let date: Date
    /// Nil when the API call failed.
    let info: AccountInfo?
    /// The period the user has selected in the companion app.
    let selectedPeriod: Period
    /// Profit values keyed by period. Values are nil when no baseline has been
    /// captured yet for that period (e.g. first run of the day).
    let profits: [Period: Double?]
    /// Non-nil when the API call failed.
    let errorMessage: String?
}

/// Provides snapshots and timelines to WidgetKit.
struct Provider: TimelineProvider {
    private static let refreshInterval: TimeInterval = 15 * 60

    func placeholder(in context: Context) -> T212Entry {
        T212Entry(
            date: Date(),
            info: .placeholder,
            selectedPeriod: .weekly,
            profits: [
                .daily:   8.12,
                .weekly:  47.23,
                .monthly: 213.00,
                .yearly:  nil,
                .allTime: 1073.64,
            ],
            errorMessage: nil
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (T212Entry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        Task {
            completion(await loadEntry())
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<T212Entry>) -> Void) {
        Task {
            let entry = await loadEntry()
            let next = Date().addingTimeInterval(Self.refreshInterval)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    // MARK: - Private

    private func loadEntry() async -> T212Entry {
        let selectedPeriod = SnapshotStore.selectedPeriod
        do {
            let info = try await T212API.fetchAccountInfo()
            // Atomically update baselines and compute profits in one call.
            // Returns nil for a period whose baseline was just created this
            // refresh (first run, or first reading after a period rollover).
            let profits = SnapshotStore.updateAndComputeProfits(
                totalValue: info.totalValue,
                unrealizedProfitLoss: info.investments.unrealizedProfitLoss
            )
            return T212Entry(
                date: Date(),
                info: info,
                selectedPeriod: selectedPeriod,
                profits: profits,
                errorMessage: nil
            )
        } catch let err as T212Error {
            return T212Entry(
                date: Date(),
                info: nil,
                selectedPeriod: selectedPeriod,
                profits: [:],
                errorMessage: err.errorDescription
            )
        } catch {
            return T212Entry(
                date: Date(),
                info: nil,
                selectedPeriod: selectedPeriod,
                profits: [:],
                errorMessage: error.localizedDescription
            )
        }
    }
}
