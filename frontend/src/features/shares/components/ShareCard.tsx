import { useState } from 'react'
import type { FormEvent } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'

import { cancelInvitation, fetchShares, inviteToShare, removeMember } from '@/features/shares/api/endpoints'
import { Button } from '@/shared/ui/base/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/shared/ui/base/card'
import { Input } from '@/shared/ui/base/input'
import { Field } from '@/shared/ui/form/field'
import { ErrorText, NoticeText, Skeleton } from '@/shared/ui/state'
import { queryKeys } from '@/shared/api/queryKeys'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'
import { useDialog } from '@/shared/ui/dialog/dialog-context'
import { MAX_EMAIL_LENGTH } from '@/shared/lib/limits'

/**
 * 주인만 보는 공유 카드. 주소로 초대하고, 함께 쓰는 사람과 보낸 초대를 거둠
 * 받는 주소가 가입돼 있는지는 서버도 말하지 않음. 보냈다는 사실만 알림
 */
export function ShareCard({ vehicleId }: { vehicleId: string }) {
  const { t, f } = useI18n()
  const dialog = useDialog()
  const queryClient = useQueryClient()
  const { data, isPending, error: loadError } = useQuery({
    queryKey: queryKeys.shares(vehicleId),
    queryFn: () => fetchShares(vehicleId),
  })

  const [email, setEmail] = useState('')
  const [sentTo, setSentTo] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [pending, setPending] = useState(false)

  function refresh() {
    return queryClient.invalidateQueries({ queryKey: queryKeys.shares(vehicleId) })
  }

  async function handleInvite(event: FormEvent) {
    event.preventDefault()
    setError(null)
    setSentTo(null)
    setPending(true)

    try {
      const address = email.trim()
      await inviteToShare(vehicleId, address)
      setSentTo(address)
      setEmail('')
      await refresh()
    } catch (caught) {
      setError(errorMessage(caught, t, t.shares.inviteFailed))
    } finally {
      setPending(false)
    }
  }

  async function handleRemove(action: () => Promise<void>, message: string, confirmLabel: string) {
    if (!(await dialog.confirm(message, { confirmLabel, destructive: true }))) {
      return
    }
    setError(null)
    try {
      await action()
    } catch (caught) {
      setError(errorMessage(caught, t, t.shares.removeFailed))
    }
    await refresh()
  }

  const used = data === undefined ? 0 : data.members.length + data.invitations.length
  const full = data !== undefined && used >= data.limit

  return (
    <Card size="sm">
      <CardHeader>
        <CardTitle>{t.shares.title}</CardTitle>
        <CardDescription>{t.shares.hint}</CardDescription>
      </CardHeader>
      <CardContent className="flex flex-col gap-5">
        {isPending ? (
          <Skeleton className="h-16" />
        ) : loadError !== null ? (
          <ErrorText message={errorMessage(loadError, t, t.shares.loadFailed)} />
        ) : (
          (data.members.length > 0 || data.invitations.length > 0) && (
            <ul className="flex flex-col gap-3">
              {data.members.map((member) => (
                <li key={member.id} className="flex items-center justify-between gap-3">
                  <div className="flex min-w-0 flex-col">
                    <span className="truncate text-body text-strong">{member.nickname}</span>
                    <span className="truncate text-caption text-muted-foreground">{member.email}</span>
                  </div>
                  <Button
                    size="sm"
                    variant="ghost"
                    aria-label={t.shares.removeLabel(member.nickname)}
                    onClick={() =>
                      void handleRemove(
                        () => removeMember(vehicleId, member.id),
                        t.shares.removeConfirm(member.nickname),
                        t.shares.remove,
                      )
                    }
                  >
                    {t.shares.remove}
                  </Button>
                </li>
              ))}
              {data.invitations.map((invitation) => (
                <li key={invitation.id} className="flex items-center justify-between gap-3">
                  <div className="flex min-w-0 flex-col">
                    <span className="truncate text-body text-foreground">{invitation.email}</span>
                    <span className="text-caption text-muted-foreground">
                      {t.shares.pending(f.date(invitation.expiresAt.slice(0, 10)))}
                    </span>
                  </div>
                  <Button
                    size="sm"
                    variant="ghost"
                    aria-label={t.shares.cancelLabel(invitation.email)}
                    onClick={() =>
                      void handleRemove(
                        () => cancelInvitation(vehicleId, invitation.id),
                        t.shares.cancelConfirm(invitation.email),
                        t.shares.cancel,
                      )
                    }
                  >
                    {t.shares.cancel}
                  </Button>
                </li>
              ))}
            </ul>
          )
        )}

        {sentTo !== null && <NoticeText message={t.shares.sent(sentTo)} />}
        {error !== null && <ErrorText message={error} />}

        {full ? (
          <p className="text-caption text-muted-foreground">{t.shares.full(f.count(data.limit))}</p>
        ) : (
          <form onSubmit={handleInvite} className="flex flex-col gap-3">
            <Field label={t.shares.email} htmlFor="share-email" hint={t.shares.emailHint}>
              <Input
                id="share-email"
                type="email"
                autoComplete="off"
                required
                maxLength={MAX_EMAIL_LENGTH}
                value={email}
                onChange={(event) => setEmail(event.target.value)}
              />
            </Field>
            <div>
              <Button type="submit" size="sm" disabled={pending || email.trim() === ''}>
                {pending ? t.shares.sending : t.shares.invite}
              </Button>
            </div>
          </form>
        )}
      </CardContent>
    </Card>
  )
}
