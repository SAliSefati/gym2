<script setup lang="ts">
import { computed } from 'vue'

import DashboardLayout from '@/layouts/DashboardLayout.vue'
import { messages } from '@/locales/fa-IR'
import { useAuthStore } from '@/stores/auth'
import { formatJalaliWeekday } from '@/utils/date'
import { toPersianDigits } from '@/utils/format'

const auth = useAuthStore()

const today = formatJalaliWeekday(new Date())
const roleLabel = computed(() => (auth.role ? messages.roles[auth.role] : ''))
const displayPhone = computed(() => toPersianDigits(auth.user?.phone ?? ''))
</script>

<template>
  <DashboardLayout>
    <section class="welcome">
      <p class="welcome__date">{{ today }}</p>
      <h1>
        {{ messages.dashboard.welcome }}{{ auth.displayName ? `، ${auth.displayName}` : '' }}
      </h1>
      <p class="muted">
        {{ messages.dashboard.role }}:
        <strong>{{ roleLabel }}</strong>
      </p>
    </section>

    <div class="grid">
      <article class="card">
        <h2 class="card__title">{{ messages.dashboard.profile }}</h2>
        <dl class="details">
          <div>
            <dt>{{ messages.dashboard.email }}</dt>
            <dd dir="ltr">{{ auth.user?.email }}</dd>
          </div>
          <div>
            <dt>{{ messages.dashboard.phone }}</dt>
            <dd dir="ltr">{{ displayPhone }}</dd>
          </div>
        </dl>
      </article>

      <article class="card">
        <h2 class="card__title">گام‌های بعدی</h2>
        <p class="muted">{{ messages.dashboard.sessionNote }}</p>
      </article>
    </div>
  </DashboardLayout>
</template>

<style scoped>
.welcome {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin-block-end: var(--space-5);
}

.welcome__date {
  font-size: 0.82rem;
  color: var(--color-primary-strong);
  margin: 0;
}

.grid {
  display: grid;
  gap: var(--space-4);
  grid-template-columns: 1fr;
}

.details {
  display: flex;
  flex-direction: column;
  gap: var(--space-3);
  margin: 0;
}

.details div {
  display: flex;
  justify-content: space-between;
  gap: var(--space-3);
  border-block-end: 1px dashed var(--color-border);
  padding-block-end: var(--space-2);
}

.details div:last-child {
  border-block-end: 0;
  padding-block-end: 0;
}

.details dt {
  color: var(--color-ink-muted);
  font-size: 0.85rem;
}

.details dd {
  margin: 0;
  font-weight: 500;
  font-size: 0.88rem;
}

@media (min-width: 768px) {
  .grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
