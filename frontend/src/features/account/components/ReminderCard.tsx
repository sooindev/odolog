import { useState } from 'react'

import { updateProfile } from '@/features/account/api/endpoints'
import type { UserResponse } from '@/features/auth/api/types'
import { useAuth } from '@/features/auth/context/AuthContext'
import { Card, CardContent } from '@/shared/ui/base/card'
import { ErrorText } from '@/shared/ui/state'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'

/** 주 1회 정비 알림 메일. 고르는 즉시 저장(저장 버튼 없음) */
export function ReminderCard({ user }: { user: UserResponse }) {
  const { replaceUser } = useAuth()
  const { t } = useI18n()
  const [pending, setPending] = useState(false)
  // 누른 값을 바로 보여 줌. 응답을 기다리면 눌러도 안 바뀐 것처럼 보임. 실패하면 저장값으로 돌아감
  const [shown, setShown] = useState<boolean | null>(null)
  const checked = shown ?? user.reminderEmail
  const [failure, setFailure] = useState<{ caught: unknown } | null>(null)

  async function toggle(next: boolean) {
    setPending(true)
    setShown(next)
    setFailure(null)
    try {
      replaceUser(await updateProfile({ reminderEmail: next }))
    } catch (caught) {
      setFailure({ caught })
    } finally {
      setShown(null)
      setPending(false)
    }
  }

  return (
    <Card>
      <CardContent className="flex flex-col gap-3">
        <label htmlFor="reminder-email" className="flex w-fit cursor-pointer items-center gap-2 text-body text-foreground">
          <input
            id="reminder-email"
            type="checkbox"
            className="size-4 accent-primary"
            checked={checked}
            disabled={pending}
            aria-describedby="reminder-email-hint"
            onChange={(event) => void toggle(event.target.checked)}
          />
          {t.profile.reminder.toggle}
        </label>
        <p id="reminder-email-hint" className="text-caption text-muted-foreground">
          {checked ? t.profile.reminder.on(user.email) : t.profile.reminder.off}
        </p>
        {failure !== null && <ErrorText message={errorMessage(failure.caught, t, t.profile.reminder.failed)} />}
      </CardContent>
    </Card>
  )
}
