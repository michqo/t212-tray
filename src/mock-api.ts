import type { AccountInfo } from "./types.js";
import { mockScenarios, parseMockScenario } from "./mock-data.js";

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export async function fetchMockAccountInfo(): Promise<AccountInfo | null> {
  // Read from process.env directly so vi.stubEnv works in tests
  const delayMs = parseInt(process.env.MOCK_API_DELAY_MS ?? "0", 10);
  const scenario = parseMockScenario(process.env.MOCK_ACCOUNT_DATA_SCENARIO);

  if (delayMs > 0) {
    await sleep(delayMs);
  }

  if (scenario === "error") {
    console.log("[MOCK] Simulating API error - returning null");
    return null;
  }

  const data = mockScenarios[scenario];
  console.log(`[MOCK] Returning scenario: ${scenario}`);

  // Return a shallow copy so tests cannot mutate the source data
  return {
    ...data,
    cash: { ...data.cash },
    investments: { ...data.investments },
  };
}
