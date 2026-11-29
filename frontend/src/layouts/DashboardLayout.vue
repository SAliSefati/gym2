<script setup lang="ts">
import { computed } from 'vue'
import { RouterLink, useRouter } from 'vue-router'

import { messages } from '@/locales/fa-IR'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const router = useRouter()

const roleLabel = computed(() =>
  auth.role ? messages.roles[auth.role] : '',
)

async function handleLogout(): Promise<void> {
  await auth.logout()
  await router.push({ name: 'login' })
}
</script>

<template>
  <div class="dashboard">
    <aside class="dashboard__sidebar">
      <RouterLink :to="{ name: 'dashboard' }" class="dashboard__brand">
        <span class="dashboard__brand-mark">ب</span>
        <span>{{ messages.app.shortName }}</span>
      </RouterLink>

      <nav class="dashboard__nav" aria-label="ناوبری اصلی">
        <RouterLink :to="{ name: 'dashboard' }" class="dashboard__nav-link">
          {{ messages.nav.dashboard }}
        </RouterLink>
      </nav>

      <button type="button" class="btn btn--danger dashboard__logout" @click="handleLogout">
        {{ messages.dashboard.logout }}
      </button>
    </aside>

    <div class="dashboard__content">
      <header class="dashboard__topbar">
        <div class="dashboard__user">
          <span class="dashboard__user-name">{{ auth.displayName }}</span>
          <span class="dashboard__role">{{ roleLabel }}</span>
        </div>
      </header>

      <main class="dashboard__main">
        <slot />
      </main>
    </div>
  </div>
</template>

<style scoped>
.dashboard {
  min-height: 100vh;
  display: grid;
  grid-template-columns: 1fr;
  background-color: var(--color-surface-alt);
}

.dashboard__sidebar {
  display: none;
  flex-direction: column;
  gap: var(--space-5);
  padding: var(--space-5);
  background-color: #0f766e;
  color: #ecfdf5;
}

.dashboard__brand {
  display: flex;
  align-items: center;
  gap: var(--space-2);
  color: #ffffff;
  font-weight: 700;
  font-size: 1.05rem;
  text-decoration: none;
}

.dashboard__brand-mark {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 34px;
  height: 34px;
  border-radius: 10px;
  background-color: #5eead4;
  color: #134e4a;
  font-weight: 700;
}

.dashboard__nav {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.dashboard__nav-link {
  padding: 10px 12px;
  border-radius: var(--radius-sm);
  color: #ccfbf1;
  text-decoration: none;
  font-weight: 500;
}

.dashboard__nav-link:hover,
.dashboard__nav-link.router-link-active {
  background-color: rgba(255, 255, 255, 0.14);
  color: #ffffff;
}

.dashboard__logout {
  margin-block-start: auto;
  justify-content: center;
  background-color: rgba(255, 255, 255, 0.08);
  border-color: rgba(255, 255, 255, 0.24);
  color: #ecfdf5;
}

.dashboard__content {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.dashboard__topbar {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: var(--space-4);
  padding: var(--space-4) var(--space-5);
  background-color: var(--color-surface);
  border-block-end: 1px solid var(--color-border);
}

.dashboard__user {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  line-height: 1.5;
}

.dashboard__user-name {
  font-weight: 600;
  font-size: 0.92rem;
}

.dashboard__role {
  font-size: 0.75rem;
  color: var(--color-ink-muted);
}

.dashboard__main {
  padding: var(--space-5) var(--space-4) var(--space-7);
}

@media (min-width: 960px) {
  .dashboard {
    grid-template-columns: 260px 1fr;
  }

  .dashboard__sidebar {
    display: flex;
    position: sticky;
    inset-block-start: 0;
    height: 100vh;
  }

  .dashboard__main {
    padding: var(--space-6);
  }
}
</style>
