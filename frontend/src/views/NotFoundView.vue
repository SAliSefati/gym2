<script setup lang="ts">
import { RouterLink } from 'vue-router'

import { messages } from '@/locales/fa-IR'
</script>

<template>
  <main class="not-found">
    <p class="not-found__code">۴۰۴</p>
    <h1>{{ messages.notFound.title }}</h1>
    <p class="muted">{{ messages.notFound.body }}</p>
    <RouterLink :to="{ name: 'dashboard' }" class="btn btn--primary">
      {{ messages.notFound.action }}
    </RouterLink>
  </main>
</template>

<style scoped>
.not-found {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: var(--space-3);
  text-align: center;
  padding: var(--space-5);
}

.not-found__code {
  font-size: 3rem;
  font-weight: 700;
  color: var(--color-primary);
  margin: 0;
}

.btn {
  margin-block-start: var(--space-4);
  text-decoration: none;
}
</style>
