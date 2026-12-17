import { expect, test } from '@playwright/test'

test('opens the 3D studio, changes a finish, and saves a design', async ({ page }) => {
  await page.goto('/')

  await expect(page.getByRole('heading', { name: 'Make room for a little glow.' })).toBeVisible()
  await expect(page.getByTestId('product-viewer').locator('canvas')).toBeVisible()

  await page.getByRole('button', { name: 'Choose Forest finish' }).click()
  await expect(page.getByRole('button', { name: 'Choose Forest finish' })).toHaveAttribute('aria-pressed', 'true')

  await page.getByLabel('Name your design').fill('Docker smoke test')
  await page.getByRole('button', { name: 'Save design' }).click()
  await expect(page.getByText('Docker smoke test')).toBeVisible()
  await expect(page.getByText('Forest', { exact: true }).last()).toBeVisible()
})
