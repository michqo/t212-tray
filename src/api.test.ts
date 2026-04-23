import { describe, it, expect, vi, afterEach } from "vitest";
import { fetchAccountInfo } from "./api.js";
import { mockScenarios } from "./mock-data.js";
import { formatAccountTooltip } from "./tray.js";

// TESTING_MODE=true is set globally in vitest.config.ts, so fetchAccountInfo
// will always delegate to fetchMockAccountInfo in this suite.

describe("fetchAccountInfo (testing mode routing)", () => {
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  it("routes to mock and returns normal scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "normal");
    const result = await fetchAccountInfo();
    expect(result).toEqual(mockScenarios.normal);
  });

  it("routes to mock and returns profitable scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "profitable");
    const result = await fetchAccountInfo();
    expect(result).toEqual(mockScenarios.profitable);
  });

  it("routes to mock and returns loss scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "loss");
    const result = await fetchAccountInfo();
    expect(result).toEqual(mockScenarios.loss);
  });

  it("routes to mock and returns null for error scenario", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "error");
    const result = await fetchAccountInfo();
    expect(result).toBeNull();
  });
});

// ---------------------------------------------------------------------------
// End-to-end: fetchAccountInfo → formatAccountTooltip
// Validates that mock data flows correctly through the full rendering path.
// ---------------------------------------------------------------------------

describe("fetchAccountInfo + formatAccountTooltip (end-to-end)", () => {
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  it("profitable scenario produces an 'up' tooltip", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "profitable");
    const info = await fetchAccountInfo();
    const { tooltip, isUp } = formatAccountTooltip(info);

    expect(isUp).toBe(true);
    expect(tooltip).toContain("P&L: USD 4500.00");
  });

  it("loss scenario produces a 'down' tooltip", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "loss");
    const info = await fetchAccountInfo();
    const { tooltip, isUp } = formatAccountTooltip(info);

    expect(isUp).toBe(false);
    expect(tooltip).toContain("P&L: USD -1500.00");
  });

  it("error scenario produces the fallback error tooltip", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "error");
    const info = await fetchAccountInfo();
    const { tooltip, isUp } = formatAccountTooltip(info);

    expect(tooltip).toBe("Failed to fetch T212 data");
    expect(isUp).toBe(true);
  });

  it("breakeven scenario: P&L of 1.00 is treated as up", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "breakeven");
    const info = await fetchAccountInfo();
    const { isUp } = formatAccountTooltip(info);

    expect(isUp).toBe(true);
  });
});
