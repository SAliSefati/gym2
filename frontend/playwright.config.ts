import { defineConfig, devices } from '@playwright/test'

/**
 * End-to-end configuration. Playwright browsers are not installed in the current
 * sandbox, so `npm run test:e2e` requires `npx playwright install chromium` and a
 * running backend + dev server first.
 */
export default defineConfig({
  testDir: './tests/e2e',
  timeout: 30_000,
  expect: { timeout: 5_000 },
  fullyParallel: false,
  retries: process.env.CI ? 1 : 0,
  reporter: 'list',
  use: {
    baseURL: process.env.E2E_BASE_URL ?? 'http://127.0.0.1:3000',
    trace: 'on-first-retry',
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
})
