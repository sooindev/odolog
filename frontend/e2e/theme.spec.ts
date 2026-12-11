import { expect, test } from '@playwright/test'

import { errorGuard, signUp, uniqueEmail } from './helpers.ts'

// 폰 폭. 헤더의 토글은 sm 미만에서 숨기므로 푸터의 토글로 바꿀 수 있어야 함
test.use({ viewport: { width: 375, height: 740 }, hasTouch: true, isMobile: true })

const guard = errorGuard()

test.beforeEach(({ page }) => {
  guard.reset()
  guard.watch(page)
})

test.afterEach(async () => {
  await guard.closeAll()
  expect(guard.errors).toEqual([])
})

test('폰 폭에서도 로그인 전·후 모두 화면 모드를 바꿀 수 있다 — 헤더 대신 푸터에서', async ({ page }) => {
  await page.emulateMedia({ colorScheme: 'light' })
  await page.goto('/')
  const html = page.locator('html')
  await expect(html).not.toHaveClass(/\bdark\b/)

  // 보이는 토글은 하나(푸터). 헤더 것은 숨김
  const visibleDark = page.getByRole('button', { name: '다크' }).locator('visible=true')
  await expect(visibleDark).toHaveCount(1)
  await visibleDark.click()
  await expect(html).toHaveClass(/\bdark\b/)

  // 새로고침해도 유지
  await page.reload()
  await expect(html).toHaveClass(/\bdark\b/)

  // 로그인 화면에서도
  await page.goto('/login')
  await page.getByRole('button', { name: '라이트' }).locator('visible=true').click()
  await expect(html).not.toHaveClass(/\bdark\b/)

  // 로그인 뒤 다른 화면에서도
  await signUp(page, uniqueEmail('theme'))
  await page.getByRole('button', { name: '다크' }).locator('visible=true').click()
  await expect(html).toHaveClass(/\bdark\b/)
})
