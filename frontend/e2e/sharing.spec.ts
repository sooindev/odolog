import { expect, test } from '@playwright/test'

import { errorGuard, registerVehicle, shareInviteLink, signUp, uniqueEmail } from './helpers.ts'

const guard = errorGuard()

test.beforeEach(({ page }) => {
  guard.reset()
  guard.watch(page)
})

test.afterEach(async () => {
  await guard.closeAll()
  expect(guard.errors).toEqual([])
})

test('주인이 주소로 초대하면 받은 사람이 링크에서 수락해 기록을 적고, 주인만의 동작은 보이지 않으며 그만둘 수 있다', async ({ page, browser }) => {
  const ownerEmail = uniqueEmail('share-owner')
  const friendEmail = uniqueEmail('share-friend')

  await signUp(page, ownerEmail, '주인')
  const vehicleUrl = await registerVehicle(page, '12가3456', 30000)

  // 받는 사람은 다른 브라우저(쿠키가 따로)
  const friend = await guard.open(browser)
  await signUp(friend, friendEmail, '친구')

  await page.locator('#share-email').fill(friendEmail)
  await page.getByRole('button', { name: '초대 보내기' }).click()
  await expect(page.getByRole('status').filter({ hasText: friendEmail })).toBeVisible()
  await expect(page.getByText('수락 기다림')).toBeVisible()

  await friend.goto(await shareInviteLink(friendEmail))
  // 토큰은 주소창에서 바로 지움
  await expect(friend).toHaveURL(/\/vehicle-invitations\/accept$/)
  await expect(friend.getByText('주인 님이 이 차의 기록을 함께 적자고 초대했습니다.')).toBeVisible()
  await friend.getByRole('button', { name: '수락하기' }).click()
  await expect(friend).toHaveURL(vehicleUrl)

  // 공유받은 차: 기록은 적고, 차량 정보·공유·삭제는 없음
  await expect(friend.getByText('주인 님이 공유함')).toBeVisible()
  await expect(friend.getByRole('button', { name: '차량 삭제' })).toHaveCount(0)
  await expect(friend.locator('#share-email')).toHaveCount(0)
  await expect(friend.getByRole('button', { name: '정비 기록하기' }).first()).toBeVisible()

  // 목록에도 주인과 함께
  await friend.goto('/vehicles')
  await expect(friend.getByText('주인 님이 공유함')).toBeVisible()

  // 주인 쪽에는 함께 쓰는 사람으로
  await page.reload()
  await expect(page.getByText(friendEmail)).toBeVisible()

  // 그만두면 목록으로 돌아가고 그 차는 다시 열리지 않음(404)
  await friend.goto(vehicleUrl)
  await friend.getByRole('button', { name: '공유 그만두기' }).click()
  await expect(friend).toHaveURL(/\/vehicles$/)
  await expect(friend.getByText('주인 님이 공유함')).toHaveCount(0)
})
