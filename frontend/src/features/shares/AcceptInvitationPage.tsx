import { useEffect, useState } from 'react'
import { useLocation, useNavigate, useSearchParams } from 'react-router'
import { useQuery, useQueryClient } from '@tanstack/react-query'

import { acceptInvitation, previewInvitation } from '@/features/shares/api/endpoints'
import { Button } from '@/shared/ui/base/button'
import { Card, CardContent } from '@/shared/ui/base/card'
import { ErrorText, NoticeText, Skeleton } from '@/shared/ui/state'
import { FormActions, Page } from '@/shared/ui/layout/page'
import { ApiError } from '@/shared/api/client'
import { queryKeys } from '@/shared/api/queryKeys'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'

/**
 * 공유 초대 링크. 로그인한 뒤에(보호 라우트) 어느 차인지 보이고 버튼을 눌러야 수락
 * 열기만 해서 받지 않는 이유는 메일 보안 검사기가 링크를 미리 열어도 들어가지 않게
 */
export function AcceptInvitationPage() {
  const { t } = useI18n()
  const [params] = useSearchParams()
  const navigate = useNavigate()
  const location = useLocation()
  const queryClient = useQueryClient()
  // 주소의 토큰은 읽자마자 history.state 로 옮김. 주소창에 남지 않고 새로고침에는 남게
  const [token] = useState(
    () => params.get('token') ?? (location.state as { token?: string } | null)?.token ?? '',
  )

  useEffect(() => {
    if (params.has('token')) {
      navigate(location.pathname, { replace: true, state: { token } })
    }
  }, [params, token, location.pathname, navigate])

  const { data: preview, isPending, error: previewError } = useQuery({
    queryKey: ['vehicle-invitation', token],
    queryFn: () => previewInvitation(token),
    enabled: token !== '',
    retry: false,
  })

  const [pending, setPending] = useState(false)
  const [failure, setFailure] = useState<unknown>(null)

  async function handleAccept() {
    setFailure(null)
    setPending(true)
    try {
      const vehicle = await acceptInvitation(token)
      // 목록·홈에 새 차가 보이게
      queryClient.removeQueries({ queryKey: queryKeys.allVehicles() })
      navigate(`/vehicles/${vehicle.id}`, { replace: true })
    } catch (caught) {
      setFailure(caught)
      setPending(false)
    }
  }

  const linkInvalid =
    token === '' ||
    (previewError instanceof ApiError && previewError.code === 'SHARE_LINK_INVALID') ||
    (failure instanceof ApiError && failure.code === 'SHARE_LINK_INVALID')

  if (linkInvalid) {
    return (
      <Page title={t.shares.accept.title}>
        <Card>
          <CardContent className="flex flex-col gap-4">
            <ErrorText message={t.shares.accept.invalidLink} />
            <p className="text-caption leading-relaxed text-muted-foreground">{t.shares.accept.invalidLinkDetail}</p>
          </CardContent>
        </Card>
      </Page>
    )
  }

  if (isPending) {
    return (
      <Page title={t.shares.accept.title}>
        <Skeleton className="h-32" />
      </Page>
    )
  }

  if (preview === undefined) {
    return (
      <Page title={t.shares.accept.title}>
        <ErrorText message={errorMessage(previewError, t, t.shares.accept.loadFailed)} />
      </Page>
    )
  }

  return (
    <Page
      title={t.shares.accept.title}
      description={t.shares.accept.description(preview.ownerNickname)}
    >
      <Card>
        <CardContent className="flex flex-col gap-4">
          <div className="flex flex-col gap-1">
            <p className="text-eyebrow text-muted-foreground uppercase">{preview.plateNumber}</p>
            <p className="text-section text-strong">
              {preview.manufacturer} {preview.modelName}
            </p>
          </div>
          <p className="text-caption leading-relaxed text-muted-foreground">{t.shares.accept.detail}</p>
          {preview.mine && <NoticeText message={t.shares.accept.mine} />}
          {preview.alreadyMember && <NoticeText message={t.shares.accept.already} />}
          {failure !== null && <ErrorText message={errorMessage(failure, t, t.shares.accept.failed)} />}
          {!preview.mine && (
            <FormActions>
              <Button type="button" onClick={handleAccept} disabled={pending}>
                {pending ? t.shares.accept.submitting : t.shares.accept.submit}
              </Button>
            </FormActions>
          )}
        </CardContent>
      </Card>
    </Page>
  )
}
