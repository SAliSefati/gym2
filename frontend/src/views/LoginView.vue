<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'

import AlertBanner from '@/components/AlertBanner.vue'
import AppButton from '@/components/AppButton.vue'
import AppInput from '@/components/AppInput.vue'
import AuthLayout from '@/layouts/AuthLayout.vue'
import { messages } from '@/locales/fa-IR'
import { resolveErrorMessage } from '@/services/errors'
import { useAuthStore } from '@/stores/auth'
import {
  normalizeIdentifier,
  validateIdentifier,
  validatePassword,
} from '@/utils/validation'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()

const identifier = ref('')
const password = ref('')
const rememberMe = ref(false)
const showPassword = ref(false)
const loading = ref(false)
const formError = ref('')
const errors = ref<{ identifier: string | null; password: string | null }>({
  identifier: null,
  password: null,
})

const passwordFieldType = computed(() => (showPassword.value ? 'text' : 'password'))
const passwordToggleLabel = computed(() =>
  showPassword.value ? messages.auth.hidePassword : messages.auth.showPassword,
)

function validate(): boolean {
  errors.value.identifier = validateIdentifier(identifier.value)
  errors.value.password = validatePassword(password.value)
  return !errors.value.identifier && !errors.value.password
}

async function onSubmit(): Promise<void> {
  formError.value = ''
  if (!validate()) return

  loading.value = true
  try {
    await auth.login({
      identifier: normalizeIdentifier(identifier.value),
      password: password.value,
      remember_me: rememberMe.value,
    })

    const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : null
    await router.push(redirect ?? { name: 'dashboard' })
  } catch (error) {
    formError.value = resolveErrorMessage(error)
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <AuthLayout>
    <header class="auth-head">
      <h1>{{ messages.auth.loginTitle }}</h1>
      <p class="muted">{{ messages.auth.loginSubtitle }}</p>
    </header>

    <AlertBanner :message="formError" tone="error" />

    <form novalidate @submit.prevent="onSubmit">
      <AppInput
        v-model="identifier"
        :label="messages.auth.identifier"
        :placeholder="messages.auth.identifierPlaceholder"
        name="identifier"
        inputmode="text"
        autocomplete="username"
        dir="ltr"
        required
        :error="errors.identifier"
      />

      <AppInput
        v-model="password"
        :label="messages.auth.password"
        :placeholder="messages.auth.passwordPlaceholder"
        :type="passwordFieldType"
        name="password"
        autocomplete="current-password"
        dir="ltr"
        required
        :error="errors.password"
      >
        <template #trailing>
          <button
            type="button"
            class="field__trailing"
            :aria-label="passwordToggleLabel"
            :aria-pressed="showPassword"
            @click="showPassword = !showPassword"
          >
            {{ passwordToggleLabel }}
          </button>
        </template>
      </AppInput>

      <div class="auth-row">
        <label class="checkbox">
          <input v-model="rememberMe" type="checkbox" name="remember_me" />
          <span>{{ messages.auth.rememberMe }}</span>
        </label>

        <RouterLink :to="{ name: 'forgot-password' }">
          {{ messages.auth.forgotPassword }}
        </RouterLink>
      </div>

      <AppButton type="submit" block :loading="loading" loading-label="در حال ورود…">
        {{ messages.auth.submitLogin }}
      </AppButton>
    </form>

    <p class="auth-switch">
      {{ messages.auth.noAccount }}
      <RouterLink :to="{ name: 'register' }">{{ messages.auth.goRegister }}</RouterLink>
    </p>
  </AuthLayout>
</template>

<style scoped>
.auth-head {
  margin-block-end: var(--space-5);
}

.auth-head h1 {
  margin-block-end: 6px;
}

.auth-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--space-3);
  margin-block-end: var(--space-5);
  font-size: 0.88rem;
}

.checkbox {
  display: inline-flex;
  align-items: center;
  gap: var(--space-2);
  cursor: pointer;
  color: var(--color-ink-muted);
}

.checkbox input {
  width: 16px;
  height: 16px;
  accent-color: var(--color-primary);
}

.auth-switch {
  margin-block-start: var(--space-5);
  text-align: center;
  font-size: 0.9rem;
  color: var(--color-ink-muted);
}
</style>
