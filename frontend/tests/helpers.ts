import { createPinia, setActivePinia, type Pinia } from 'pinia'
import { createMemoryHistory, createRouter, type Router } from 'vue-router'

import type { AuthUser } from '@/types/auth'

const Stub = { template: '<div />' }

export function createTestRouter(): Router {
  return createRouter({
    history: createMemoryHistory(),
    routes: [
      { path: '/', name: 'home', component: Stub },
      { path: '/dashboard', name: 'dashboard', component: Stub },
      { path: '/login', name: 'login', component: Stub },
      { path: '/register', name: 'register', component: Stub },
      { path: '/forgot-password', name: 'forgot-password', component: Stub },
    ],
  })
}

export function createTestPinia(): Pinia {
  const pinia = createPinia()
  setActivePinia(pinia)
  return pinia
}

export function sampleUser(overrides: Partial<AuthUser> = {}): AuthUser {
  return {
    id: 'user-1',
    full_name: 'علی رضایی',
    email: 'ali@example.com',
    phone: '+989121234567',
    role: 'student',
    is_active: true,
    created_at: '2026-11-29T10:00:00Z',
    ...overrides,
  }
}
