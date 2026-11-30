import { fileURLToPath, URL } from 'node:url'

import vue from '@vitejs/plugin-vue'
import { defineConfig } from 'vitest/config'

// The dev server binds to all interfaces so the Cloud preview can reach it.
// Only the exact hostnames listed in VITE_ALLOWED_HOSTS (comma separated) are
// accepted; nothing is allow-listed by default.
const port = Number(process.env.PORT ?? 3000)
const allowedHosts = (process.env.VITE_ALLOWED_HOSTS ?? '')
  .split(',')
  .map((host) => host.trim())
  .filter(Boolean)

/**
 * XAMPP serves the built application from a sub-directory
 * (http://localhost/club-management/), so the production bundle must use that
 * base path — see docs/ADR/ADR-0007-xampp-local-deployment.md.
 * The dev server keeps the root base so hot reload stays at the root URL.
 */
function normalizeBase(value: string): string {
  const trimmed = (value ?? '').trim() || '/'
  const withLeading = trimmed.startsWith('/') ? trimmed : `/${trimmed}`
  return withLeading.endsWith('/') ? withLeading : `${withLeading}/`
}

const buildBase = normalizeBase(process.env.VITE_BASE_PATH ?? '/club-management/')

export default defineConfig(({ command }) => ({
  base: command === 'build' ? buildBase : '/',
  plugins: [vue()],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  server: {
    host: '0.0.0.0',
    port,
    strictPort: true,
    allowedHosts,
    proxy: {
      '/api': {
        target: process.env.VITE_PROXY_TARGET ?? 'http://127.0.0.1:8000',
        changeOrigin: true,
      },
    },
  },
  test: {
    environment: 'jsdom',
    globals: true,
    include: ['tests/**/*.spec.ts'],
    exclude: ['tests/e2e/**'],
    css: false,
  },
}))
