import { afterEach, describe, expect, it, vi } from 'vitest'

const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
const IPAD = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15'
const CHROME_IOS = 'Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/140.0 Mobile/15E148 Safari/604.1'
const DESKTOP = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Safari/537.36'

// 모듈 안에 제안을 들고 있어 시험마다 새로 읽음
async function fresh() {
  vi.resetModules()
  return import('@/shared/lib/install')
}

function promptEvent() {
  const event = new Event('beforeinstallprompt', { cancelable: true }) as Event & {
    prompt: () => Promise<void>
    userChoice: Promise<{ outcome: string }>
  }
  event.prompt = vi.fn(async () => {})
  event.userChoice = Promise.resolve({ outcome: 'accepted' })
  return event
}

describe('install — 홈 화면 설치 상태', () => {
  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('iOS 사파리면 공유 메뉴 안내. 아이패드는 맥으로 자칭해도 터치로 가른다', async () => {
    const { installState } = await fresh()

    expect(installState(IPHONE, 5)).toBe('ios')
    expect(installState(IPAD, 5)).toBe('ios')
    expect(installState(IPAD, 0)).toBe('unavailable')
    // iOS 크롬은 메뉴 위치가 달라 안내하지 않음
    expect(installState(CHROME_IOS, 5)).toBe('unavailable')
    expect(installState(DESKTOP, 0)).toBe('unavailable')
  })

  it('브라우저가 제안을 주면 기본 띠를 막고 버튼으로, 설치를 받아들이면 설치됨', async () => {
    const { installState, promptInstall, startInstallSupport } = await fresh()
    startInstallSupport(false)
    const event = promptEvent()

    window.dispatchEvent(event)

    expect(event.defaultPrevented).toBe(true)
    expect(installState(DESKTOP, 0)).toBe('prompt')
    await promptInstall()
    expect(event.prompt).toHaveBeenCalled()
    expect(installState(DESKTOP, 0)).toBe('installed')
  })

  it('이미 홈 화면 앱으로 열렸으면 설치됨', async () => {
    vi.stubGlobal('matchMedia', (query: string) => ({ matches: query === '(display-mode: standalone)' }))
    const { installState } = await fresh()

    expect(installState(IPHONE, 5)).toBe('installed')
  })
})
