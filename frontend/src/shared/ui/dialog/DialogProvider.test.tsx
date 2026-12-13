import { act, cleanup, fireEvent, screen, waitFor } from '@testing-library/react'
import { useEffect } from 'react'
import { afterEach, describe, expect, it } from 'vitest'

import { useDialog } from '@/shared/ui/dialog/dialog-context'
import type { DialogValue } from '@/shared/ui/dialog/dialog-context'
import { answerDialog, renderWithProviders } from '@/shared/lib/renderWithProviders'

// 시험용. 창을 여는 함수를 밖으로 꺼냄
const opener: { current: DialogValue | null } = { current: null }
function Probe() {
  const value = useDialog()
  useEffect(() => {
    opener.current = value
  }, [value])
  return null
}

describe('DialogProvider — 앱 안의 확인·알림 창', () => {
  afterEach(cleanup)

  it('확인을 누르면 true, 취소를 누르면 false 로 끝나고 사전 문구의 줄바꿈을 그대로 보인다', async () => {
    renderWithProviders(<Probe />)

    let answer: Promise<boolean>
    act(() => {
      answer = opener.current!.confirm('첫 줄\n둘째 줄')
    })
    expect((await screen.findByRole('alertdialog')).textContent).toContain('첫 줄\n둘째 줄')
    await answerDialog('확인')
    await expect(answer!).resolves.toBe(true)

    act(() => {
      answer = opener.current!.confirm('다시')
    })
    await answerDialog('취소')
    await expect(answer!).resolves.toBe(false)
  })

  it('Esc 는 취소다', async () => {
    renderWithProviders(<Probe />)

    let answer: Promise<boolean>
    act(() => {
      answer = opener.current!.confirm('지울까요?', { confirmLabel: '삭제', destructive: true })
    })
    const popup = await screen.findByRole('alertdialog')
    fireEvent.keyDown(popup, { key: 'Escape' })
    await expect(answer!).resolves.toBe(false)
  })

  it('지우는 확인은 첫 포커스가 취소라 Enter 한 번에 지워지지 않는다', async () => {
    renderWithProviders(<Probe />)

    act(() => {
      void opener.current!.confirm('지울까요?', { confirmLabel: '삭제', destructive: true })
    })
    await screen.findByRole('alertdialog')
    await waitFor(() => expect(document.activeElement?.textContent).toBe('취소'))
  })

  it('알림 창은 확인 버튼 하나다', async () => {
    renderWithProviders(<Probe />)

    let done: Promise<void>
    act(() => {
      done = opener.current!.alert('로그아웃하지 못했습니다.')
    })
    const popup = await screen.findByRole('alertdialog')
    expect(popup.querySelectorAll('button')).toHaveLength(1)
    await answerDialog('확인')
    await expect(done!).resolves.toBeUndefined()
  })
})
