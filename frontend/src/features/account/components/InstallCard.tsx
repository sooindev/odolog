import { Share } from 'lucide-react'
import { useState } from 'react'

import { Button } from '@/shared/ui/base/button'
import { Card, CardContent } from '@/shared/ui/base/card'
import { useI18n } from '@/shared/i18n/I18nContext'
import { promptInstall } from '@/shared/lib/install'
import type { InstallState } from '@/shared/lib/install'

/** 홈 화면에 추가. 크로미움은 설치 창, iOS 사파리는 공유 메뉴 안내. 부르는 쪽이 보일 상태만 넘김 */
export function InstallCard({ state }: { state: Extract<InstallState, 'prompt' | 'ios'> }) {
  const { t } = useI18n()
  const [pending, setPending] = useState(false)

  async function handleInstall() {
    setPending(true)
    try {
      await promptInstall()
    } finally {
      setPending(false)
    }
  }

  return (
    <Card>
      <CardContent className="flex flex-col gap-5 sm:flex-row sm:items-center sm:justify-between sm:gap-4">
        <p className="min-w-0 text-caption leading-relaxed text-muted-foreground">
          {state === 'prompt' ? (
            t.profile.install.promptDetail
          ) : (
            <>
              {t.profile.install.iosBefore}
              {/* 사파리 공유 버튼과 같은 모양. 글로만 쓰면 어느 버튼인지 찾기 어려움 */}
              <Share className="mx-1 inline size-4 align-text-bottom" aria-label={t.profile.install.shareButton} />
              {t.profile.install.iosAfter}
            </>
          )}
        </p>
        {state === 'prompt' && (
          <Button className="shrink-0" onClick={handleInstall} disabled={pending}>
            {t.profile.install.submit}
          </Button>
        )}
      </CardContent>
    </Card>
  )
}
