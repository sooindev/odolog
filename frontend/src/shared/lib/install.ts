// 홈 화면 설치 상태. 브라우저 설치 제안(beforeinstallprompt)은 화면이 뜨기 전에 올 수 있어 시작할 때부터 받아 둠

/** 크로미움의 설치 제안. 표준 타입에 없음 */
interface InstallPromptEvent extends Event {
  prompt: () => Promise<void>
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>
}

/**
 * installed: 이미 홈 화면 앱으로 열림
 * prompt: 브라우저가 설치 제안을 줌(버튼으로 띄움)
 * ios: iOS 사파리. 제안이 없어 공유 메뉴로 안내
 * unavailable: 그 밖(설치 불가 또는 이미 설치)
 */
export type InstallState = 'installed' | 'prompt' | 'ios' | 'unavailable'

let deferred: InstallPromptEvent | null = null
let installed = false
const listeners = new Set<() => void>()

function notify() {
  listeners.forEach((listener) => listener())
}

/** main.tsx 가 한 번 부름. 서비스 워커는 빌드에서만(개발 서버의 HMR 파일을 캐시하지 않게) */
export function startInstallSupport(registerWorker: boolean) {
  window.addEventListener('beforeinstallprompt', (event) => {
    // 브라우저 기본 안내 띠 대신 내 정보의 버튼으로
    event.preventDefault()
    deferred = event as InstallPromptEvent
    notify()
  })
  window.addEventListener('appinstalled', () => {
    deferred = null
    installed = true
    notify()
  })

  if (registerWorker && 'serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      // 실패해도 앱은 그대로 동작. 설치·오프라인 껍데기만 빠짐
      navigator.serviceWorker.register('/sw.js').catch(() => {})
    })
  }
}

function isStandalone() {
  const iosStandalone = (navigator as Navigator & { standalone?: boolean }).standalone === true
  return iosStandalone || window.matchMedia?.('(display-mode: standalone)').matches === true
}

/** iPhone·iPad 의 사파리. iPadOS 는 맥으로 자칭해서 터치로 가름. 다른 브라우저 앱(CriOS·FxiOS)은 홈 화면 추가가 메뉴 위치가 달라 뺌 */
function isIosSafari(userAgent: string, maxTouchPoints: number) {
  const ios = /iPhone|iPad|iPod/.test(userAgent) || (/Macintosh/.test(userAgent) && maxTouchPoints > 1)
  return ios && !/CriOS|FxiOS|EdgiOS/.test(userAgent)
}

export function installState(
  userAgent = navigator.userAgent,
  maxTouchPoints = navigator.maxTouchPoints ?? 0,
): InstallState {
  if (installed || isStandalone()) return 'installed'
  if (deferred !== null) return 'prompt'
  if (isIosSafari(userAgent, maxTouchPoints)) return 'ios'
  return 'unavailable'
}

export function subscribeInstall(listener: () => void) {
  listeners.add(listener)
  return () => {
    listeners.delete(listener)
  }
}

/** 설치 창. 한 번 쓴 제안은 다시 못 씀 */
export async function promptInstall() {
  const event = deferred
  if (event === null) return
  deferred = null
  notify()
  await event.prompt()
  const choice = await event.userChoice
  if (choice.outcome === 'accepted') {
    installed = true
    notify()
  }
}
