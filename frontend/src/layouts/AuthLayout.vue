<script setup lang="ts">
import { messages } from '@/locales/fa-IR'
</script>

<template>
  <div class="auth-layout">
    <section class="auth-layout__brand" aria-hidden="true">
      <div class="auth-layout__brand-inner">
        <p class="auth-layout__mark">باشگاه ورزشی</p>
        <h1 class="auth-layout__title">{{ messages.app.name }}</h1>
        <p class="auth-layout__tagline">{{ messages.app.tagline }}</p>
        <ul class="auth-layout__features">
          <li>رزرو آنلاین سانس مربیان</li>
          <li>برنامه تمرینی و ثبت حضور و غیاب</li>
          <li>مدیریت شهریه و عضویت ورزشکاران</li>
        </ul>
      </div>
    </section>

    <main class="auth-layout__main">
      <div class="auth-layout__card">
        <slot />
      </div>
      <p class="auth-layout__footer">© {{ new Date().getFullYear() }} {{ messages.app.name }}</p>
    </main>
  </div>
</template>

<style scoped>
.auth-layout {
  min-height: 100vh;
  display: grid;
  grid-template-columns: 1fr;
  background-color: var(--color-surface-alt);
}

.auth-layout__brand {
  display: none;
  background: linear-gradient(160deg, #0f766e 0%, #115e59 55%, #134e4a 100%);
  color: #ecfdf5;
  padding: var(--space-7) var(--space-6);
}

.auth-layout__brand-inner {
  max-width: 420px;
  margin-inline: auto;
  display: flex;
  flex-direction: column;
  gap: var(--space-4);
}

.auth-layout__mark {
  font-size: 0.85rem;
  letter-spacing: 0.08em;
  color: #99f6e4;
  margin: 0;
}

.auth-layout__title {
  color: #ffffff;
  margin: 0;
}

.auth-layout__tagline {
  color: #ccfbf1;
  font-size: 0.95rem;
  margin: 0;
}

.auth-layout__features {
  margin: var(--space-6) 0 0;
  padding: 0;
  list-style: none;
  display: flex;
  flex-direction: column;
  gap: var(--space-3);
}

.auth-layout__features li {
  padding-inline-start: var(--space-5);
  position: relative;
  font-size: 0.92rem;
  color: #e0fdf4;
}

.auth-layout__features li::before {
  content: '';
  position: absolute;
  inset-inline-start: 0;
  inset-block-start: 10px;
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background-color: #5eead4;
}

.auth-layout__main {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: var(--space-5);
  padding: var(--space-6) var(--space-4);
  min-height: 100vh;
}

.auth-layout__card {
  width: 100%;
  max-width: 460px;
  background-color: var(--color-surface);
  border: 1px solid var(--color-border);
  border-radius: var(--radius-lg);
  box-shadow: var(--shadow-card);
  padding: var(--space-6) var(--space-5);
}

.auth-layout__footer {
  font-size: 0.78rem;
  color: #94a3b8;
  margin: 0;
}

@media (min-width: 960px) {
  .auth-layout {
    grid-template-columns: 1fr 1fr;
  }

  .auth-layout__brand {
    display: flex;
    align-items: center;
  }

  .auth-layout__main {
    min-height: auto;
  }

  .auth-layout__card {
    max-width: 480px;
    padding: var(--space-7) var(--space-6);
  }
}
</style>
