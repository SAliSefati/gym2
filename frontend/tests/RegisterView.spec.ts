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

const { default: RegisterView } = await import('@/views/RegisterView.vue')

const mockedRegister = vi.mocked(authService.register)

async function mountRegister() {
  const router = createTestRouter()
  const pinia = createTestPinia()
  await router.push('/register')
  await router.isReady()

  const wrapper = mount(RegisterView, { global: { plugins: [pinia, router] } })
  return { wrapper, router }
}

async function fillValidForm(wrapper: Awaited<ReturnType<typeof mountRegister>>['wrapper']) {
  await wrapper.find('input[name="full_name"]').setValue('علی رضایی')
  await wrapper.find('input[name="email"]').setValue('ali@example.com')
  await wrapper.find('input[name="phone"]').setValue('۰۹۱۲۱۲۳۴۵۶۷')
  await wrapper.find('input[name="password"]').setValue('Passw0rd!123')
  await wrapper.find('input[name="password_confirmation"]').setValue('Passw0rd!123')
  await wrapper.find('input[name="terms_accepted"]').setValue(true)
}

beforeEach(() => {
  vi.clearAllMocks()
})

describe('RegisterView', () => {
  it('renders the Persian registration form', async () => {
    const { wrapper } = await mountRegister()

    expect(wrapper.text()).toContain(messages.auth.registerTitle)
    expect(wrapper.text()).toContain(messages.auth.fullName)
    expect(wrapper.text()).toContain(messages.auth.phone)
    expect(wrapper.text()).toContain(messages.auth.confirmPassword)
    expect(wrapper.text()).toContain(messages.auth.terms)
    expect(wrapper.text()).toContain(messages.auth.submitRegister)
  })

  it('blocks submission when the password confirmation differs', async () => {
    const { wrapper } = await mountRegister()
    await fillValidForm(wrapper)
    await wrapper.find('input[name="password_confirmation"]').setValue('Different1')

    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedRegister).not.toHaveBeenCalled()
    expect(wrapper.text()).toContain(messages.validation.passwordMismatch)
  })

  it('requires accepting the terms', async () => {
    const { wrapper } = await mountRegister()
    await fillValidForm(wrapper)
    await wrapper.find('input[name="terms_accepted"]').setValue(false)

    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedRegister).not.toHaveBeenCalled()
    expect(wrapper.text()).toContain(messages.validation.termsRequired)
  })

  it('rejects an invalid mobile number', async () => {
    const { wrapper } = await mountRegister()
    await fillValidForm(wrapper)
    await wrapper.find('input[name="phone"]').setValue('12345')

    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedRegister).not.toHaveBeenCalled()
    expect(wrapper.text()).toContain(messages.validation.phoneInvalid)
  })

  it('registers with a normalized phone and never sends a role', async () => {
    mockedRegister.mockResolvedValue(sampleUser())
    const { wrapper } = await mountRegister()
    await fillValidForm(wrapper)

    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(mockedRegister).toHaveBeenCalledTimes(1)
    const payload = mockedRegister.mock.calls[0]?.[0]
    expect(payload).toMatchObject({
      full_name: 'علی رضایی',
      email: 'ali@example.com',
      phone: '+989121234567',
      terms_accepted: true,
    })
    expect(payload).not.toHaveProperty('role')
  })

  it('shows a Persian message when the email is already registered', async () => {
    mockedRegister.mockRejectedValue({
      isAxiosError: true,
      response: { status: 409, data: { code: 'email_taken' } },
    })
    const { wrapper } = await mountRegister()
    await fillValidForm(wrapper)

    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(wrapper.text()).toContain(messages.errors.email_taken)
  })
})
