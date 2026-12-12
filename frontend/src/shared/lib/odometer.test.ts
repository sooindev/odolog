import { describe, expect, it } from 'vitest'

import { looksBigJump, looksPast } from './odometer'

describe('looksPast — 기존보다 작은 값', () => {
  it('기존보다 1km 라도 작으면 과거 기록', () => {
    expect(looksPast(44_999, 45_000)).toBe(true)
  })

  it('기존과 같으면 과거가 아니다', () => {
    expect(looksPast(45_000, 45_000)).toBe(false)
  })

  it('빈 칸(NaN)은 판정하지 않는다', () => {
    expect(looksPast(Number.NaN, 45_000)).toBe(false)
  })
})

describe('looksBigJump — 자릿수 오타로 보이는 급증', () => {
  it('3배이면서 1만km 이상 늘면 경고', () => {
    // 경계 그대로: 정확히 3배, 정확히 +10,000
    expect(looksBigJump(15_000, 5_000)).toBe(true)
  })

  it('3배에 못 미치면 아무리 많이 늘어도 경고하지 않는다', () => {
    expect(looksBigJump(89_999, 30_000)).toBe(false)
  })

  it('3배여도 1만km 미만 증가면 경고하지 않는다 — 새 차 오탐 방지', () => {
    expect(looksBigJump(300, 100)).toBe(false)
    expect(looksBigJump(14_997, 4_999)).toBe(false)
  })

  it('기존 값 0 은 첫 입력이라 경고하지 않는다', () => {
    expect(looksBigJump(120_000, 0)).toBe(false)
  })

  it('빈 칸(NaN)은 판정하지 않는다', () => {
    expect(looksBigJump(Number.NaN, 5_000)).toBe(false)
  })
})
