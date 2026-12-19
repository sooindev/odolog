import { useEffect, useState } from 'react'
import { Link, useLocation, useNavigate, useSearchParams } from 'react-router'

import { fetchMe, unsubscribeReminder } from '@/features/auth/api/endpoints'
import { useAuth } from '@/features/auth/context/AuthContext'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'
import { Button } from '@/shared/ui/base/button'
import { Card, CardContent } from '@/shared/ui/base/card'
import { ErrorText, NoticeText } from '@/shared/ui/state'
import { FormActions, Page } from '@/shared/ui/layout/page'

/**
 * 알림 메일의 수신 거부 링크. 로그인 무관, 버튼을 눌러야 끔
 * 열기만 해서 끄지 않는 이유는 메일 보안 검사기가 링크를 미리 열어도 꺼지지 않게
 */
export function UnsubscribePage() {
  const { user, replaceUser } = useAuth()
  const { t } = useI18n()
  const [params] = useSearchParams()
  const navigate = useNavigate()
  const location = useLocation()
  // 주소의 토큰은 읽자마자 history.state 로 옮김. 주소창에 남지 않고 새로고침에는 남게
  const [token] = useState(
    () => params.get('token') ?? (location.state as { token?: string } | null)?.token ?? null,
  )

  useEffect(() => {
    if (params.has('token')) {
      navigate(location.pathname, { replace: true, state: { token } })
    }
  }, [params, token, location.pathname, navigate])

  const [pending, setPending] = useState(false)
  const [done, setDone] = useState(false)
  const [failure, setFailure] = useState<{ caught: unknown } | null>(null)

  async function handleUnsubscribe() {
    setFailure(null)
    setPending(true)
    try {
      await unsubscribeReminder(token ?? '')
      setDone(true)
      // 로그인해 있으면 내 정보의 체크도 바로 꺼짐. 다른 계정의 링크였어도 끈 쪽은 그 계정이라 내 값은 그대로
      if (user !== null && user.reminderEmail) {
        fetchMe().then(replaceUser, () => {})
      }
    } catch (caught) {
      setFailure({ caught })
    } finally {
      setPending(false)
    }
  }

  if (token === null || token === '') {
    return (
      <Page title={t.reminderUnsubscribe.title}>
        <Card>
          <CardContent className="flex flex-col gap-4">
            <ErrorText message={t.reminderUnsubscribe.invalidLink} />
            <p className="text-caption leading-relaxed text-muted-foreground">{t.reminderUnsubscribe.settingsHint}</p>
          </CardContent>
        </Card>
      </Page>
    )
  }

  if (done) {
    return (
      <Page title={t.reminderUnsubscribe.title}>
        <Card>
          <CardContent className="flex flex-col gap-4">
            <NoticeText message={t.reminderUnsubscribe.done} />
            <p className="text-caption leading-relaxed text-muted-foreground">{t.reminderUnsubscribe.settingsHint}</p>
            {user !== null && (
              <FormActions>
                <Button render={<Link to="/me" />}>{t.reminderUnsubscribe.toProfile}</Button>
              </FormActions>
            )}
          </CardContent>
        </Card>
      </Page>
    )
  }

  return (
    <Page title={t.reminderUnsubscribe.title} description={t.reminderUnsubscribe.description}>
      <Card>
        <CardContent className="flex flex-col gap-4">
          {failure !== null && <ErrorText message={errorMessage(failure.caught, t, t.reminderUnsubscribe.failed)} />}
          <FormActions>
            <Button type="button" onClick={handleUnsubscribe} disabled={pending}>
              {pending ? t.reminderUnsubscribe.submitting : t.reminderUnsubscribe.submit}
            </Button>
          </FormActions>
        </CardContent>
      </Card>
    </Page>
  )
}
