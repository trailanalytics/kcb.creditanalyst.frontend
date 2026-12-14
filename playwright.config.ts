import { defineConfig } from '@playwright/test'

// The smoke suite with the API mocked (CI runs it). e2e/uat needs the real stack and has its own config (npm run test:uat).
export default defineConfig({
  testDir: './e2e',
  testIgnore: 'uat/**',
  use: { baseURL: process.env.E2E_BASE_URL ?? 'http://localhost:5173' },
  webServer: process.env.E2E_BASE_URL
    ? undefined
    : { command: 'npm run dev', url: 'http://localhost:5173', reuseExistingServer: true },
})
