import Foundation

// Mirror of the TypeScript interfaces in ../src/types.ts.
// The Trading212 API returns this exact shape from
// GET /api/v0/equity/account/summary.

struct Cash: Codable, Equatable {
    let availableToTrade: Double
    let inPies: Double
    let reservedForOrders: Double
}

struct Investments: Codable, Equatable {
    let currentValue: Double
    let realizedProfitLoss: Double
    let totalCost: Double
    let unrealizedProfitLoss: Double
}

struct AccountInfo: Codable, Equatable {
    let cash: Cash
    let currency: String
    let id: Int
    let investments: Investments
    let totalValue: Double
}

extension AccountInfo {
    /// True when the unrealized P&L is non-negative (green up arrow).
    /// Matches the `isUp` logic in ../src/tray.ts.
    var isUp: Bool { investments.unrealizedProfitLoss >= 0 }

    /// Formats a value using the account's currency code (ISO 4217).
    func formatted(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value))
            ?? String(format: "%@ %.2f", currency, value)
    }
}

/// Fake data used by the widget gallery preview and SwiftUI previews.
extension AccountInfo {
    static let placeholder = AccountInfo(
        cash: Cash(availableToTrade: 1500, inPies: 500, reservedForOrders: 50),
        currency: "USD",
        id: 0,
        investments: Investments(
            currentValue: 8300,
            realizedProfitLoss: 120,
            totalCost: 8000,
            unrealizedProfitLoss: 300
        ),
        totalValue: 10300
    )
}
