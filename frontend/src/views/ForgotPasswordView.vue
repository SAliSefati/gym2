<script setup lang="ts">
import { RouterLink } from 'vue-router'

import AuthLayout from '@/layouts/AuthLayout.vue'
import { messages } from '@/locales/fa-IR'
</script>

<template>
  <AuthLayout>
    <header class="auth-head">
      <h1>{{ messages.auth.forgotTitle }}</h1>
    </header>

    <p class="muted body">{{ messages.auth.forgotBody }}</p>

    <RouterLink :to="{ name: 'login' }" class="btn btn--ghost btn--block">
      {{ messages.auth.backToLogin }}
    </RouterLink>
  </AuthLayout>
</template>

<style scoped>
.auth-head {
  margin-block-end: var(--space-4);
}

.body {
  margin-block-end: var(--space-5);
}

.btn {
  text-decoration: none;
}
</style>
