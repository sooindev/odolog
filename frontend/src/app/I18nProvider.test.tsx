import { cleanup, fireEvent, render, screen } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { I18nProvider } from '@/app/I18nProvider'
import type { UserResponse } from '@/features/auth/api/types'
import { useI18n } from '@/shared/i18n/I18nContext'
import { LANGUAGE_STORAGE_KEY } from '@/shared/lib/preferences'

const auth = { user: null as UserResponse | null }
vi.mock('@/features/auth/context/AuthContext', () => ({
  useAuth: () => auth,
}))

/** 지금 언어의 '로그인' 과 영어로 바꾸는 단추 */
function Probe() {
  const { t, chooseLanguage } = useI18n()
  return (
    <>
      <p>{t.header.login}</p>
      <button type="button" onClick={() => chooseLanguage('EN')}>
        choose-en
      </button>
    </>
  )
}

function renderApp() {
  return render(
    <I18nProvider>
      <Probe />
    </I18nProvider>,
  )
}

describe('화면 언어 — 계정 설정 > 고른 언어 > 브라우저 추정', () => {
  beforeEach(() => {
    auth.user = null
    // 브라우저는 한국어
    vi.spyOn(navigator, 'language', 'get').mockReturnValue('ko-KR')
  })

  afterEach(() => {
    cleanup()
    localStorage.clear()
    vi.restoreAllMocks()
  })

  it('로그인 전에 고르면 화면이 그 언어가 되고 기억된다', () => {
    renderApp()
    expect(screen.getByText('로그인')).toBeTruthy()

    fireEvent.click(screen.getByText('choose-en'))

    expect(screen.getByText('Log in')).toBeTruthy()
    expect(localStorage.getItem(LANGUAGE_STORAGE_KEY)).toBe('EN')
    expect(document.documentElement.lang).toBe('en')
  })

  it('다시 와도 고른 언어로 열린다 — 브라우저 추정보다 우선', () => {
    localStorage.setItem(LANGUAGE_STORAGE_KEY, 'EN')
    renderApp()

    expect(screen.getByText('Log in')).toBeTruthy()
  })

  it('로그인하면 계정 언어가 이기고, 그 언어를 기억해 로그아웃 뒤에도 유지된다', () => {
    localStorage.setItem(LANGUAGE_STORAGE_KEY, 'KO')
    auth.user = { language: 'EN' } as UserResponse
    const { rerender } = renderApp()
    expect(screen.getByText('Log in')).toBeTruthy()
    expect(localStorage.getItem(LANGUAGE_STORAGE_KEY)).toBe('EN')

    auth.user = null
    rerender(
      <I18nProvider>
        <Probe />
      </I18nProvider>,
    )
    expect(screen.getByText('Log in')).toBeTruthy()
  })
})
