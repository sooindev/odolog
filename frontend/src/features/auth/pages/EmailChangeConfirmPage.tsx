import { useEffect, useState } from 'react'
import { Link, useLocation, useNavigate, useSearchParams } from 'react-router'

import { confirmEmailChange, fetchMe } from '@/features/auth/api/endpoints'
import { useAuth } from '@/features/auth/context/AuthContext'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'
import { ApiError } from '@/shared/api/client'
import { Button } from '@/shared/ui/base/button'
import { Card, CardContent } from '@/shared/ui/base/card'
import { ErrorText, NoticeText } from '@/shared/ui/state'
import { FormActions, Page } from '@/shared/ui/layout/page'

/**
 * 새 주소로 받은 링크. 로그인과 무관하게 버튼을 눌러야 바뀜
 * 열기만 해서 바꾸지 않는 이유는 메일 보안 검사기가 링크를 미리 열어도 바뀌지 않게
 */
export function EmailChangeConfirmPage() {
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
  // 만료·사용된 링크. 다시 눌러도 소용없어 내 정보로 안내
  const [linkError, setLinkError] = useState<string | null>(null)

  async function handleConfirm() {
    setFailure(null)
    setPending(true)

    try {
      await confirmEmailChange({ token: token ?? '' })
      setDone(true)
      // 같은 계정으로 로그인해 있으면 헤더·내 정보의 주소를 새 값으로. 실패해도 바뀐 사실은 그대로
      if (user !== null) {
        fetchMe().then(replaceUser, () => {})
      }
    } catch (caught) {
      if (caught instanceof ApiError && caught.code === 'EMAIL_CHANGE_LINK_INVALID') {
        setLinkError(errorMessage(caught, t, t.emailChange.invalidLink))
      } else {
        // 409 = 그 사이 새 주소로 다른 계정이 생김
        setFailure({ caught })
      }
    } finally {
      setPending(false)
    }
  }

  if (done) {
    return (
      <Page title={t.emailChange.title}>
        <Card>
          <CardContent className="flex flex-col gap-4">
            <NoticeText message={t.emailChange.done} />
            <FormActions>
              {user !== null ? (
                <Button render={<Link to="/me" />}>{t.emailChange.toProfile}</Button>
              ) : (
                <Button render={<Link to="/login" />}>{t.emailChange.toLogin}</Button>
              )}
            </FormActions>
          </CardContent>
        </Card>
      </Page>
    )
  }

  // 토큰 없이 직접 들어왔거나, 보낸 뒤 만료·사용된 링크로 판명
  if (token === null || token === '' || linkError !== null) {
    return (
      <Page title={t.emailChange.title} description={t.emailChange.noTokenDescription}>
        <Card>
          <CardContent className="flex flex-col gap-4">
            <ErrorText message={linkError ?? t.emailChange.invalidLink} />
            <p className="text-caption leading-relaxed text-muted-foreground">{t.emailChange.invalidLinkDetail}</p>
          </CardContent>
        </Card>
      </Page>
    )
  }

  return (
    <Page title={t.emailChange.title} description={t.emailChange.description}>
      <Card>
        <CardContent className="flex flex-col gap-4">
          {failure !== null && <ErrorText message={errorMessage(failure.caught, t, t.emailChange.failed)} />}
          <FormActions>
            <Button type="button" onClick={handleConfirm} disabled={pending}>
              {pending ? t.emailChange.submitting : t.emailChange.submit}
            </Button>
          </FormActions>
        </CardContent>
      </Card>
    </Page>
  )
}
