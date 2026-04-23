import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    globals: true,
    environment: "node",
    include: ["src/**/*.test.ts"],
    env: {
      // Enable mock mode so tests never need real API credentials
      TESTING_MODE: "true",
      // Zero delay by default - individual tests can override with vi.stubEnv
      MOCK_API_DELAY_MS: "0",
      MOCK_ACCOUNT_DATA_SCENARIO: "normal",
    },
  },
});
