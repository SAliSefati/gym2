import { expect, test } from '@playwright/test'

/**
 * Smoke flow for the authentication milestone. Requires the backend on
 * 127.0.0.1:8000 and the Vite dev server on 127.0.0.1:3000.
 */
test.describe('authentication', () => {
  test('registration page validates Persian input', async ({ page }) => {
    await page.goto('/register')

    await expect(page.locator('html')).toHaveAttribute('dir', 'rtl')
    await expect(page.getByRole('heading', { name: 'ثبت‌نام' })).toBeVisible()

    await page.getByRole('button', { name: 'ایجاد حساب کاربری' }).click()
    await expect(page.getByText('نام و نام خانوادگی را وارد کنید')).toBeVisible()

    await page.getByLabel('شماره موبایل').fill('12345')
    await page.getByLabel('نام و نام خانوادگی').fill('علی رضایی')
    await page.getByLabel('ایمیل').fill('ali@example.com')
    await page.getByRole('button', { name: 'ایجاد حساب کاربری' }).click()
    await expect(page.getByText('شماره موبایل باید با ۰۹ شروع شود و ۱۱ رقم باشد')).toBeVisible()
  })

  test('login page exposes the expected controls', async ({ page }) => {
    await page.goto('/login')

    await expect(page.getByRole('heading', { name: 'ورود به حساب کاربری' })).toBeVisible()
    await expect(page.getByLabel('شماره موبایل یا ایمیل')).toBeVisible()
    await expect(page.getByRole('link', { name: 'فراموشی رمز عبور' })).toBeVisible()
    await expect(page.getByRole('button', { name: 'ورود', exact: true })).toBeVisible()
  })
})
