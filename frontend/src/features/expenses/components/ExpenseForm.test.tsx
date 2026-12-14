import { cleanup, fireEvent, screen } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { ExpenseForm } from '@/features/expenses/components/ExpenseForm'
import type { ExpenseResponse } from '@/features/expenses/api/types'
import { renderWithProviders } from '@/shared/lib/renderWithProviders'

vi.mock('@/features/expenses/api/endpoints', () => ({
  registerExpense: vi.fn(),
  updateExpense: vi.fn(),
}))

const { registerExpense, updateExpense } = await import('@/features/expenses/api/endpoints')

const RECORD: ExpenseResponse = {
  id: 'expenseAAAAA',
  category: 'INSURANCE',
  amount: 4567,
  currency: 'USD',
  expenseDate: '2026-09-01',
  memo: '연간 보험',
}

/** 실제로 실린 필드만. undefined 는 JSON 에서 빠짐 */
function sentFields() {
  const request = vi.mocked(updateExpense).mock.calls[0][2]
  return Object.fromEntries(Object.entries(request).filter(([, value]) => value !== undefined))
}

describe('ExpenseForm', () => {
  afterEach(cleanup)

  beforeEach(() => {
    vi.mocked(registerExpense).mockReset().mockResolvedValue(RECORD)
    vi.mocked(updateExpense).mockReset().mockResolvedValue(RECORD)
    vi.stubGlobal('matchMedia', () => ({
      matches: false,
      addEventListener: () => {},
      removeEventListener: () => {},
    }))
  })

  it('등록은 고른 종류와 최소 단위 금액을 보낸다', async () => {
    const onSaved = vi.fn()
    renderWithProviders(<ExpenseForm vehicleId="vehicle00001" record={null} onSaved={onSaved} onCancel={() => {}} />)

    fireEvent.change(screen.getByLabelText('종류'), { target: { value: 'TOLL' } })
    fireEvent.change(screen.getByLabelText(/금액/), { target: { value: '3200' } })
    fireEvent.click(screen.getByRole('button', { name: '등록' }))

    await vi.waitFor(() => expect(onSaved).toHaveBeenCalled())
    const [, request] = vi.mocked(registerExpense).mock.calls[0]
    expect(request).toMatchObject({ category: 'TOLL', amount: 3200 })
    expect(request.memo).toBeUndefined()
  })

  it('수정은 기록의 통화로 읽고, 메모만 고치면 메모만 보낸다', async () => {
    const onSaved = vi.fn()
    renderWithProviders(<ExpenseForm vehicleId="vehicle00001" record={RECORD} onSaved={onSaved} onCancel={() => {}} />)

    // 4567 USD 최소 단위 → 45.67, 라벨도 기록의 통화
    expect(screen.getByLabelText(/금액 \(USD\)/)).toHaveProperty('value', '45.67')
    fireEvent.change(screen.getByLabelText(/메모/), { target: { value: '' } })
    fireEvent.click(screen.getByRole('button', { name: '저장' }))

    await vi.waitFor(() => expect(onSaved).toHaveBeenCalled())
    expect(sentFields()).toEqual({ memo: '' })
  })

  it('아무것도 안 고치면 요청 없이 닫는다', async () => {
    const onCancel = vi.fn()
    renderWithProviders(<ExpenseForm vehicleId="vehicle00001" record={RECORD} onSaved={() => {}} onCancel={onCancel} />)

    fireEvent.click(screen.getByRole('button', { name: '저장' }))

    await vi.waitFor(() => expect(onCancel).toHaveBeenCalled())
    expect(updateExpense).not.toHaveBeenCalled()
  })
})
