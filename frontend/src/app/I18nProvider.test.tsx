import { cleanup, fireEvent, render, screen } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { I18nProvider } from '@/app/I18nProvider'
import { LanguageToggle } from '@/app/layout/LanguageToggle'
import type { UserResponse } from '@/features/auth/api/types'
import { useI18n } from '@/shared/i18n/I18nContext'
import { LANGUAGE_STORAGE_KEY } from '@/shared/lib/preferences'

const auth = { user: null as UserResponse | null }
vi.mock('@/features/auth/context/AuthContext', () => ({
  useAuth: () => auth,
}))

function LoginWord() {
  const { t } = useI18n()
  return <p>{t.header.login}</p>
}

function renderApp() {
  return render(
    <I18nProvider>
      <LoginWord />
      <LanguageToggle />
    </I18nProvider>,
  )
}

describe('로그인 전 언어 고르기', () => {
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

  it('버튼은 지금 언어를 보이고, 누르면 다른 언어가 되며 기억된다', () => {
    renderApp()
    expect(screen.getByText('로그인')).toBeTruthy()

    // 이름표는 두 언어를 함께. 한국어를 못 읽는 사람도 찾게
    const toggle = screen.getByRole('button', { name: '언어 · Language: 한국어' })
    fireEvent.click(toggle)

    expect(screen.getByText('Log in')).toBeTruthy()
    expect(localStorage.getItem(LANGUAGE_STORAGE_KEY)).toBe('EN')
    expect(document.documentElement.lang).toBe('en')
    expect(screen.getByRole('button', { name: 'Language · 언어: English' })).toBeTruthy()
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
        <LoginWord />
        <LanguageToggle />
      </I18nProvider>,
    )
    expect(screen.getByText('Log in')).toBeTruthy()
  })
})
