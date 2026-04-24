import WidgetKit
import SwiftUI

struct WidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: T212Entry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallView(entry: entry)
        default:
            MediumView(entry: entry)
        }
    }
}

// MARK: - Small

private struct SmallView: View {
    let entry: T212Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Trading212")
                .font(.caption2)
                .foregroundStyle(.secondary)

            if let info = entry.info {
                // Total value
                Text(info.formatted(info.totalValue))
                    .font(.system(.title3, design: .rounded).bold())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                // Selected period profit
                ProfitRow(
                    profit: entry.profits[entry.selectedPeriod] ?? nil,
                    label: entry.selectedPeriod.shortLabel,
                    info: info,
                    font: .caption.bold()
                )

                Spacer(minLength: 0)

                Text(updatedLabel(entry.date))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                ErrorBody(message: entry.errorMessage)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Medium

private struct MediumView: View {
    let entry: T212Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header row
            HStack {
                Text("Trading212")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(updatedLabel(entry.date))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if let info = entry.info {
                // Total value + selected period (prominent)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(info.formatted(info.totalValue))
                        .font(.system(.title2, design: .rounded).bold())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    ProfitRow(
                        profit: entry.profits[entry.selectedPeriod] ?? nil,
                        label: entry.selectedPeriod.label,
                        info: info,
                        font: .callout.bold()
                    )
                }

                Spacer(minLength: 0)

                // All five periods in small columns
                HStack(spacing: 0) {
                    ForEach(Period.allCases, id: \.self) { period in
                        PeriodColumn(
                            period: period,
                            profit: entry.profits[period] ?? nil,
                            info: info,
                            isSelected: period == entry.selectedPeriod
                        )
                        if period != Period.allCases.last {
                            Spacer(minLength: 0)
                        }
                    }
                }
            } else {
                ErrorBody(message: entry.errorMessage)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Reusable sub-views

/// Arrow + value + period label in a single row.
private struct ProfitRow: View {
    let profit: Double?
    let label: String
    let info: AccountInfo
    let font: Font

    var body: some View {
        if let profit {
            HStack(spacing: 3) {
                Image(systemName: profit >= 0 ? "arrow.up.right" : "arrow.down.right")
                Text(info.formatted(abs(profit)))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(label)
                    .foregroundStyle(.secondary)
            }
            .font(font)
            .foregroundStyle(profit >= 0 ? Color.green : Color.red)
        } else {
            HStack(spacing: 3) {
                Text("--")
                Text(label)
                    .foregroundStyle(.secondary)
            }
            .font(font)
            .foregroundStyle(.secondary)
        }
    }
}

/// One column in the medium widget's period strip.
private struct PeriodColumn: View {
    let period: Period
    let profit: Double?
    let info: AccountInfo
    let isSelected: Bool

    private var profitColor: Color {
        guard let p = profit else { return .secondary }
        return p >= 0 ? .green : .red
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(period.shortLabel)
                .font(.caption2)
                .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                .fontWeight(isSelected ? .semibold : .regular)

            if let p = profit {
                Text(info.formatted(p))
                    .font(.caption.bold())
                    .foregroundStyle(profitColor)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            } else {
                Text("--")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct ErrorBody: View {
    let message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message ?? "Unavailable")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private func updatedLabel(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "HH:mm"
    return "Updated " + f.string(from: date)
}

// MARK: - Previews

#Preview(as: .systemSmall) {
    T212Widget()
} timeline: {
    T212Entry(
        date: .now,
        info: .placeholder,
        selectedPeriod: .weekly,
        profits: [.daily: 8.12, .weekly: 47.23, .monthly: 213.0, .yearly: nil, .allTime: 1073.64],
        errorMessage: nil
    )
}

#Preview(as: .systemMedium) {
    T212Widget()
} timeline: {
    T212Entry(
        date: .now,
        info: .placeholder,
        selectedPeriod: .weekly,
        profits: [.daily: 8.12, .weekly: 47.23, .monthly: 213.0, .yearly: nil, .allTime: 1073.64],
        errorMessage: nil
    )
    T212Entry(
        date: .now,
        info: nil,
        selectedPeriod: .weekly,
        profits: [:],
        errorMessage: "Invalid API key or secret."
    )
}
