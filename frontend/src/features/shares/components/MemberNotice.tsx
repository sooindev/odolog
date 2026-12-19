import { useState } from 'react'

import { leaveShare } from '@/features/shares/api/endpoints'
import { Button } from '@/shared/ui/base/button'
import { ErrorText } from '@/shared/ui/state'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'
import { useDialog } from '@/shared/ui/dialog/dialog-context'

/**
 * 공유받은 차의 안내와 그만두기. 차량 삭제 자리(괘선 아래 맨 끝)에 둠
 * 그만두면 그 차는 다시 보이지 않음. 적은 기록은 차에 남음
 */
export function MemberNotice({
  vehicleId,
  ownerNickname,
  onLeft,
}: {
  vehicleId: string
  ownerNickname: string
  onLeft: () => void
}) {
  const { t } = useI18n()
  const dialog = useDialog()
  const [pending, setPending] = useState(false)
  const [error, setError] = useState<string | null>(null)

  async function handleLeave() {
    if (!(await dialog.confirm(t.shares.leaveConfirm(ownerNickname), { confirmLabel: t.shares.leave, destructive: true }))) {
      return
    }
    setError(null)
    setPending(true)
    try {
      await leaveShare(vehicleId)
      onLeft()
    } catch (caught) {
      setError(errorMessage(caught, t, t.shares.leaveFailed))
      setPending(false)
    }
  }

  return (
    <div className="flex flex-col gap-4 border-t border-border pt-8">
      {error !== null && <ErrorText message={error} />}
      {/* -ml-3.5: 버튼 안쪽 여백만큼 당겨 글자를 안내문 왼쪽 선에 맞춤 */}
      <div className="flex flex-col items-start gap-2">
        <p className="text-caption text-muted-foreground">{t.shares.memberNote(ownerNickname)}</p>
        <Button variant="destructive" size="sm" className="-ml-3.5" disabled={pending} onClick={handleLeave}>
          {pending ? t.common.deleting : t.shares.leave}
        </Button>
      </div>
    </div>
  )
}
