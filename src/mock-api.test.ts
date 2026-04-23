import { describe, it, expect, vi, afterEach } from "vitest";
import {
  parseMockScenario,
  mockScenarios,
  MOCK_SCENARIOS,
} from "./mock-data.js";
import { fetchMockAccountInfo } from "./mock-api.js";

// ---------------------------------------------------------------------------
// parseMockScenario
// ---------------------------------------------------------------------------

describe("parseMockScenario", () => {
  it("returns 'normal' when input is undefined", () => {
    expect(parseMockScenario(undefined)).toBe("normal");
  });

  it("returns 'normal' for an unknown scenario name", () => {
    expect(parseMockScenario("unicorn")).toBe("normal");
  });

  it("returns 'normal' for an empty string", () => {
    expect(parseMockScenario("")).toBe("normal");
  });

  it.each(MOCK_SCENARIOS)("accepts valid scenario '%s' unchanged", (name) => {
    expect(parseMockScenario(name)).toBe(name);
  });
});

// ---------------------------------------------------------------------------
// fetchMockAccountInfo - data correctness per scenario
// ---------------------------------------------------------------------------

describe("fetchMockAccountInfo", () => {
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  it("returns normal scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "normal");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios.normal);
  });

  it("returns profitable scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "profitable");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios.profitable);
  });

  it("returns loss scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "loss");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios.loss);
  });

  it("returns breakeven scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "breakeven");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios.breakeven);
  });

  it("returns big-portfolio scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "big-portfolio");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios["big-portfolio"]);
  });

  it("returns zero-cash scenario data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "zero-cash");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios["zero-cash"]);
  });

  it("returns null for the error scenario", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "error");
    const result = await fetchMockAccountInfo();
    expect(result).toBeNull();
  });

  it("falls back to normal for an unknown scenario string", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "does-not-exist");
    const result = await fetchMockAccountInfo();
    expect(result).toEqual(mockScenarios.normal);
  });
});

// ---------------------------------------------------------------------------
// fetchMockAccountInfo - isolation / side-effect safety
// ---------------------------------------------------------------------------

describe("fetchMockAccountInfo - data isolation", () => {
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  it("returns a copy, not the same object reference", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "normal");
    const result = await fetchMockAccountInfo();
    expect(result).not.toBe(mockScenarios.normal);
  });

  it("mutating the returned object does not affect the source data", async () => {
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "normal");

    const result = await fetchMockAccountInfo();
    if (result) {
      result.totalValue = 999999;
    }

    const second = await fetchMockAccountInfo();
    expect(second?.totalValue).toBe(mockScenarios.normal.totalValue);
  });
});

// ---------------------------------------------------------------------------
// fetchMockAccountInfo - delay behaviour
// ---------------------------------------------------------------------------

describe("fetchMockAccountInfo - simulated delay", () => {
  afterEach(() => {
    vi.unstubAllEnvs();
    vi.useRealTimers();
  });

  it("resolves immediately when MOCK_API_DELAY_MS is 0", async () => {
    vi.stubEnv("MOCK_API_DELAY_MS", "0");
    vi.stubEnv("MOCK_ACCOUNT_DATA_SCENARIO", "normal");

    const start = Date.now();
    await fetchMockAccountInfo();
    expect(Date.now() - start).toBeLessThan(50);
  });
});

// ---------------------------------------------------------------------------
// mockScenarios data integrity
// ---------------------------------------------------------------------------

describe("mockScenarios data integrity", () => {
  const nonErrorScenarios = Object.entries(mockScenarios) as [
    string,
    (typeof mockScenarios)[keyof typeof mockScenarios],
  ][];

  it.each(nonErrorScenarios)(
    "%s: totalValue is a finite positive number",
    (_name, data) => {
      expect(Number.isFinite(data.totalValue)).toBe(true);
      expect(data.totalValue).toBeGreaterThan(0);
    }
  );

  it.each(nonErrorScenarios)(
    "%s: availableToTrade is non-negative",
    (_name, data) => {
      expect(data.cash.availableToTrade).toBeGreaterThanOrEqual(0);
    }
  );

  it.each(nonErrorScenarios)(
    "%s: currency is a non-empty string",
    (_name, data) => {
      expect(typeof data.currency).toBe("string");
      expect(data.currency.length).toBeGreaterThan(0);
    }
  );
});
