import { flushPromises, mount } from '@vue/test-utils'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { messages } from '@/locales/fa-IR'
import * as authService from '@/services/auth'
import { createTestPinia, createTestRouter, sampleUser } from './helpers'

vi.mock('@/services/auth', () => ({
  login: vi.fn(),
  register: vi.fn(),
  refreshSession: vi.fn(),
  logout: vi.fn(),
  fetchProfile: vi.fn(),
  updateProfile: vi.fn(),
}))

const { default: LoginView } = await import('@/views/LoginView.vue')

const mockedLogin = vi.mocked(authService.login)

async function mountLogin() {
  const router = createTestRouter()
  const pinia = createTestPinia()
  await router.push('/login')
  await router.isReady()

  const wrapper = mount(LoginView, { global: { plugins: [pinia, router] } })
  return { wrapper, router }
}

beforeEach(() => {
  vi.clearAllMocks()
})

describe('LoginView', () => {
  it('renders the Persian login form', async () => {
    const { wrapper } = await mountLogin()

    expect(wrapper.text()).toContain(messages.auth.loginTitle)
    expect(wrapper.text()).toContain(messages.auth.identifier)
    expect(wrapper.text()).toContain(messages.auth.password)
    expect(wrapper.text()).toContain(messages.auth.rememberMe)
    expect(wrapper.text()).toContain(messages.auth.forgotPassword)
    expect(wrapper.find('input[name="identifier"]').exists()).toBe(true)
    expect(wrapper.find('input[name="password"]').attributes('type')).toBe('password')
  })

  it('shows validation messages and does not call the API on empty submit', async () => {
    const { wrapper } = await mountLogin()

    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedLogin).not.toHaveBeenCalled()
    expect(wrapper.text()).toContain(messages.validation.identifierRequired)
    expect(wrapper.text()).toContain(messages.validation.passwordRequired)
  })

  it('rejects an invalid mobile number', async () => {
    const { wrapper } = await mountLogin()

    await wrapper.find('input[name="identifier"]').setValue('0912')
    await wrapper.find('input[name="password"]').setValue('Passw0rd!123')
    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedLogin).not.toHaveBeenCalled()
    expect(wrapper.text()).toContain(messages.validation.phoneInvalid)
  })

  it('toggles password visibility', async () => {
    const { wrapper } = await mountLogin()
    const toggle = wrapper.find('button[aria-label]')

    await toggle.trigger('click')
    expect(wrapper.find('input[name="password"]').attributes('type')).toBe('text')

    await toggle.trigger('click')
    expect(wrapper.find('input[name="password"]').attributes('type')).toBe('password')
  })

  it('logs in with a normalized Persian-digit phone and navigates to the dashboard', async () => {
    mockedLogin.mockResolvedValue({
      access_token: 'access-token',
      token_type: 'bearer',
      expires_in: 900,
      user: sampleUser(),
    })
    const { wrapper, router } = await mountLogin()

    await wrapper.find('input[name="identifier"]').setValue('۰۹۱۲۱۲۳۴۵۶۷')
    await wrapper.find('input[name="password"]').setValue('Passw0rd!123')
    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedLogin).toHaveBeenCalledWith({
      identifier: '+989121234567',
      password: 'Passw0rd!123',
      remember_me: false,
    })
    expect(router.currentRoute.value.name).toBe('dashboard')
  })

  it('shows a Persian message when credentials are rejected', async () => {
    mockedLogin.mockRejectedValue({
      isAxiosError: true,
      response: { status: 401, data: { code: 'invalid_credentials' } },
    })
    const { wrapper } = await mountLogin()

    await wrapper.find('input[name="identifier"]').setValue('ali@example.com')
    await wrapper.find('input[name="password"]').setValue('Passw0rd!123')
    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(wrapper.text()).toContain(messages.errors.invalid_credentials)
    expect(wrapper.find('[role="alert"]').exists()).toBe(true)
  })
})
