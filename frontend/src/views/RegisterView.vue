<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink, useRouter } from 'vue-router'

import AlertBanner from '@/components/AlertBanner.vue'
import AppButton from '@/components/AppButton.vue'
import AppInput from '@/components/AppInput.vue'
import PasswordStrength from '@/components/PasswordStrength.vue'
import AuthLayout from '@/layouts/AuthLayout.vue'
import { messages } from '@/locales/fa-IR'
import { resolveErrorMessage } from '@/services/errors'
import { useAuthStore } from '@/stores/auth'
import {
  normalizePhone,
  validateConfirmation,
  validateEmail,
  validateFullName,
  validatePassword,
  validatePhone,
} from '@/utils/validation'

const auth = useAuthStore()
const router = useRouter()

const fullName = ref('')
const email = ref('')
const phone = ref('')
const password = ref('')
const confirmation = ref('')
const termsAccepted = ref(false)
const showPassword = ref(false)

const loading = ref(false)
const formError = ref('')
const success = ref('')

const errors = ref({
  fullName: null as string | null,
  email: null as string | null,
  phone: null as string | null,
  password: null as string | null,
  confirmation: null as string | null,
  terms: null as string | null,
})

const passwordFieldType = computed(() => (showPassword.value ? 'text' : 'password'))
const passwordToggleLabel = computed(() =>
  showPassword.value ? messages.auth.hidePassword : messages.auth.showPassword,
)

function validate(): boolean {
  errors.value.fullName = validateFullName(fullName.value)
  errors.value.email = validateEmail(email.value)
  errors.value.phone = validatePhone(phone.value)
  errors.value.password = validatePassword(password.value)
  errors.value.confirmation = validateConfirmation(password.value, confirmation.value)
  errors.value.terms = termsAccepted.value ? null : messages.validation.termsRequired

  return Object.values(errors.value).every((error) => error === null)
}

async function onSubmit(): Promise<void> {
  formError.value = ''
  success.value = ''
  if (!validate()) return

  loading.value = true
  try {
    await auth.register({
      full_name: fullName.value.trim(),
      email: email.value.trim().toLowerCase(),
      phone: normalizePhone(phone.value),
      password: password.value,
      // Public registration always produces a student; the client never sends a role.
      terms_accepted: termsAccepted.value,
    })

    success.value = messages.auth.registerSuccess
    await router.push({ name: 'login' })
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
      <h1>{{ messages.auth.registerTitle }}</h1>
      <p class="muted">{{ messages.auth.registerSubtitle }}</p>
    </header>

    <AlertBanner :message="formError" tone="error" />
    <AlertBanner :message="success" tone="success" />

    <form novalidate @submit.prevent="onSubmit">
      <AppInput
        v-model="fullName"
        :label="messages.auth.fullName"
        :placeholder="messages.auth.fullNamePlaceholder"
        name="full_name"
        autocomplete="name"
        required
        :error="errors.fullName"
      />

      <AppInput
        v-model="email"
        :label="messages.auth.email"
        :placeholder="messages.auth.emailPlaceholder"
        type="email"
        name="email"
        inputmode="email"
        autocomplete="email"
        dir="ltr"
        required
        :error="errors.email"
      />

      <AppInput
        v-model="phone"
        :label="messages.auth.phone"
        :placeholder="messages.auth.phonePlaceholder"
        type="tel"
        name="phone"
        inputmode="tel"
        autocomplete="tel"
        dir="ltr"
        required
        :hint="messages.auth.phoneHint"
        :error="errors.phone"
      />

      <AppInput
        v-model="password"
        :label="messages.auth.password"
        :placeholder="messages.auth.passwordPlaceholder"
        :type="passwordFieldType"
        name="password"
        autocomplete="new-password"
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

      <PasswordStrength :password="password" />

      <AppInput
        v-model="confirmation"
        :label="messages.auth.confirmPassword"
        :placeholder="messages.auth.confirmPasswordPlaceholder"
        :type="passwordFieldType"
        name="password_confirmation"
        autocomplete="new-password"
        dir="ltr"
        required
        :error="errors.confirmation"
      />

      <div class="terms">
        <label class="checkbox">
          <input v-model="termsAccepted" type="checkbox" name="terms_accepted" />
          <span>{{ messages.auth.terms }}</span>
        </label>
        <p v-if="errors.terms" class="field__error" role="alert">{{ errors.terms }}</p>
      </div>

      <AppButton type="submit" block :loading="loading" loading-label="در حال ایجاد حساب…">
        {{ messages.auth.submitRegister }}
      </AppButton>
    </form>

    <p class="auth-switch">
      {{ messages.auth.haveAccount }}
      <RouterLink :to="{ name: 'login' }">{{ messages.auth.goLogin }}</RouterLink>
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

.terms {
  margin-block-end: var(--space-5);
}

.checkbox {
  display: inline-flex;
  align-items: flex-start;
  gap: var(--space-2);
  font-size: 0.88rem;
  color: var(--color-ink-muted);
  cursor: pointer;
}

.checkbox input {
  width: 16px;
  height: 16px;
  margin-block-start: 6px;
  accent-color: var(--color-primary);
}

.auth-switch {
  margin-block-start: var(--space-5);
  text-align: center;
  font-size: 0.9rem;
  color: var(--color-ink-muted);
}
</style>
