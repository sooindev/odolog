import { useSyncExternalStore } from 'react'

import { installState, subscribeInstall } from '@/shared/lib/install'
import type { InstallState } from '@/shared/lib/install'

/** 홈 화면 설치 상태. 브라우저가 제안을 주거나 설치가 끝나면 다시 그림 */
export function useInstallState(): InstallState {
  return useSyncExternalStore(subscribeInstall, () => installState())
}
