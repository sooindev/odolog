import { expect, test } from '@playwright/test'

import { errorGuard, signUp, uniqueEmail } from './helpers.ts'

// 폰 폭. 헤더의 세 칸 토글은 sm 미만에서 숨기고, 반대 모드로 바꾸는 버튼 하나를 헤더에 둠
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

test('폰 폭에서도 로그인 전·후 모두 헤더에서 화면 모드를 바꿀 수 있다', async ({ page }) => {
  await page.emulateMedia({ colorScheme: 'light' })
  await page.goto('/')
  const html = page.locator('html')
  const header = page.locator('header')
  await expect(html).not.toHaveClass(/\bdark\b/)

  // 세 칸 토글은 숨김, 버튼 하나만 보임
  await expect(header.getByRole('group', { name: '화면 모드' })).toBeHidden()
  await header.getByRole('button', { name: '다크 모드로 바꾸기' }).click()
  await expect(html).toHaveClass(/\bdark\b/)

  // 새로고침해도 유지, 버튼은 반대쪽을 가리킴
  await page.reload()
  await expect(html).toHaveClass(/\bdark\b/)

  // 로그인 화면에서도
  await page.goto('/login')
  await header.getByRole('button', { name: '라이트 모드로 바꾸기' }).click()
  await expect(html).not.toHaveClass(/\bdark\b/)

  // 로그인 뒤에도. 닉네임·로그아웃과 함께 한 줄에 들어감
  await signUp(page, uniqueEmail('theme'))
  await header.getByRole('button', { name: '다크 모드로 바꾸기' }).click()
  await expect(html).toHaveClass(/\bdark\b/)
  await expect(header.getByRole('button', { name: '로그아웃' })).toBeVisible()
  expect(await page.evaluate('document.documentElement.scrollWidth')).toBe(375)
})
