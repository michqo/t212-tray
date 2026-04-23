import type { AccountInfo } from "./types.js";

export const MOCK_SCENARIOS = [
  "normal",
  "profitable",
  "loss",
  "breakeven",
  "big-portfolio",
  "zero-cash",
  "error",
] as const;

export type MockScenario = (typeof MOCK_SCENARIOS)[number];

export function parseMockScenario(raw: string | undefined): MockScenario {
  if (raw && (MOCK_SCENARIOS as readonly string[]).includes(raw)) {
    return raw as MockScenario;
  }
  if (raw) {
    console.warn(`[MOCK] Unknown scenario "${raw}", falling back to "normal"`);
  }
  return "normal";
}

export const mockScenarios: Record<
  Exclude<MockScenario, "error">,
  AccountInfo
> = {
  // Everyday balanced account with moderate gains
  normal: {
    cash: {
      availableToTrade: 1500.0,
      inPies: 500.0,
      reservedForOrders: 50.0,
    },
    currency: "USD",
    id: 1001,
    investments: {
      currentValue: 8300.0,
      realizedProfitLoss: 120.0,
      totalCost: 8000.0,
      unrealizedProfitLoss: 300.0,
    },
    totalValue: 10300.0,
  },

  // Strong market day - large positive P&L
  profitable: {
    cash: {
      availableToTrade: 3200.0,
      inPies: 800.0,
      reservedForOrders: 0,
    },
    currency: "USD",
    id: 1001,
    investments: {
      currentValue: 18500.0,
      realizedProfitLoss: 1200.0,
      totalCost: 14000.0,
      unrealizedProfitLoss: 4500.0,
    },
    totalValue: 22500.0,
  },

  // Bad day - deep in the red
  loss: {
    cash: {
      availableToTrade: 800.0,
      inPies: 200.0,
      reservedForOrders: 0,
    },
    currency: "USD",
    id: 1001,
    investments: {
      currentValue: 5500.0,
      realizedProfitLoss: -300.0,
      totalCost: 7000.0,
      unrealizedProfitLoss: -1500.0,
    },
    totalValue: 6500.0,
  },

  // Nearly flat - just barely positive (tests the >= 0 boundary)
  breakeven: {
    cash: {
      availableToTrade: 2000.0,
      inPies: 0,
      reservedForOrders: 100.0,
    },
    currency: "EUR",
    id: 1002,
    investments: {
      currentValue: 5001.0,
      realizedProfitLoss: 0,
      totalCost: 5000.0,
      unrealizedProfitLoss: 1.0,
    },
    totalValue: 7001.0,
  },

  // High-value portfolio - tests large number formatting
  "big-portfolio": {
    cash: {
      availableToTrade: 25000.0,
      inPies: 10000.0,
      reservedForOrders: 500.0,
    },
    currency: "USD",
    id: 1003,
    investments: {
      currentValue: 485000.0,
      realizedProfitLoss: 15000.0,
      totalCost: 450000.0,
      unrealizedProfitLoss: 35000.0,
    },
    totalValue: 520000.0,
  },

  // All-in with zero available cash - tests edge case display
  "zero-cash": {
    cash: {
      availableToTrade: 0,
      inPies: 0,
      reservedForOrders: 0,
    },
    currency: "GBP",
    id: 1004,
    investments: {
      currentValue: 12500.0,
      realizedProfitLoss: 450.0,
      totalCost: 11000.0,
      unrealizedProfitLoss: 1500.0,
    },
    totalValue: 12500.0,
  },
};
