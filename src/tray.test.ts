import { describe, it, expect } from "vitest";
import { formatAccountTooltip } from "./tray.js";
import { mockScenarios } from "./mock-data.js";

// ---------------------------------------------------------------------------
// Original unit tests (kept as-is)
// ---------------------------------------------------------------------------

describe("formatAccountTooltip", () => {
  it("formats positive P&L correctly", () => {
    const info = {
      cash: { availableToTrade: 5000, inPies: 0, reservedForOrders: 0 },
      currency: "EUR",
      id: 1,
      investments: {
        currentValue: 5000,
        realizedProfitLoss: 0,
        totalCost: 4500,
        unrealizedProfitLoss: 500,
      },
      totalValue: 10000,
    };

    const result = formatAccountTooltip(info);

    expect(result.tooltip).toContain("Total: EUR 10000.00");
    expect(result.tooltip).toContain("Cash: EUR 5000.00");
    expect(result.tooltip).toContain("P&L: EUR 500.00");
    expect(result.isUp).toBe(true);
  });

  it("formats negative P&L correctly", () => {
    const info = {
      cash: { availableToTrade: 4000, inPies: 0, reservedForOrders: 0 },
      currency: "USD",
      id: 1,
      investments: {
        currentValue: 5000,
        realizedProfitLoss: 0,
        totalCost: 5500,
        unrealizedProfitLoss: -500,
      },
      totalValue: 9000,
    };

    const result = formatAccountTooltip(info);

    expect(result.tooltip).toContain("Total: USD 9000.00");
    expect(result.tooltip).toContain("Cash: USD 4000.00");
    expect(result.tooltip).toContain("P&L: USD -500.00");
    expect(result.isUp).toBe(false);
  });

  it("handles null info", () => {
    const result = formatAccountTooltip(null);

    expect(result.tooltip).toBe("Failed to fetch T212 data");
    expect(result.isUp).toBe(true);
  });
});

// ---------------------------------------------------------------------------
// Scenario-based tests using mock data
// ---------------------------------------------------------------------------

describe("formatAccountTooltip - mock scenarios", () => {
  it("normal: moderate gain renders as up with correct values", () => {
    const result = formatAccountTooltip(mockScenarios.normal);

    expect(result.isUp).toBe(true);
    expect(result.tooltip).toContain("Total: USD 10300.00");
    expect(result.tooltip).toContain("Cash: USD 1500.00");
    expect(result.tooltip).toContain("P&L: USD 300.00");
  });

  it("profitable: large gain renders as up with correct values", () => {
    const result = formatAccountTooltip(mockScenarios.profitable);

    expect(result.isUp).toBe(true);
    expect(result.tooltip).toContain("Total: USD 22500.00");
    expect(result.tooltip).toContain("Cash: USD 3200.00");
    expect(result.tooltip).toContain("P&L: USD 4500.00");
  });

  it("loss: negative P&L renders as down with correct values", () => {
    const result = formatAccountTooltip(mockScenarios.loss);

    expect(result.isUp).toBe(false);
    expect(result.tooltip).toContain("Total: USD 6500.00");
    expect(result.tooltip).toContain("Cash: USD 800.00");
    expect(result.tooltip).toContain("P&L: USD -1500.00");
  });

  it("breakeven: tiny positive P&L is treated as up", () => {
    const result = formatAccountTooltip(mockScenarios.breakeven);

    expect(result.isUp).toBe(true);
    expect(result.tooltip).toContain("Total: EUR 7001.00");
    expect(result.tooltip).toContain("Cash: EUR 2000.00");
    expect(result.tooltip).toContain("P&L: EUR 1.00");
  });

  it("big-portfolio: large numbers format with two decimal places", () => {
    const result = formatAccountTooltip(mockScenarios["big-portfolio"]);

    expect(result.isUp).toBe(true);
    expect(result.tooltip).toContain("Total: USD 520000.00");
    expect(result.tooltip).toContain("Cash: USD 25000.00");
    expect(result.tooltip).toContain("P&L: USD 35000.00");
  });

  it("zero-cash: available cash shows as 0.00", () => {
    const result = formatAccountTooltip(mockScenarios["zero-cash"]);

    expect(result.isUp).toBe(true);
    expect(result.tooltip).toContain("Cash: GBP 0.00");
    expect(result.tooltip).toContain("P&L: GBP 1500.00");
  });
});

// ---------------------------------------------------------------------------
// Tooltip structure invariants
// ---------------------------------------------------------------------------

describe("formatAccountTooltip - tooltip structure", () => {
  const allScenarios = Object.entries(mockScenarios) as [
    string,
    (typeof mockScenarios)[keyof typeof mockScenarios],
  ][];

  it.each(allScenarios)(
    "%s: tooltip always contains Total, Cash, and P&L lines",
    (_name, data) => {
      const result = formatAccountTooltip(data);

      expect(result.tooltip).toMatch(/Total:/);
      expect(result.tooltip).toMatch(/Cash:/);
      expect(result.tooltip).toMatch(/P&L:/);
    }
  );

  it.each(allScenarios)(
    "%s: isUp reflects the sign of unrealizedProfitLoss",
    (_name, data) => {
      const result = formatAccountTooltip(data);
      const expectedUp = data.investments.unrealizedProfitLoss >= 0;

      expect(result.isUp).toBe(expectedUp);
    }
  );
});
