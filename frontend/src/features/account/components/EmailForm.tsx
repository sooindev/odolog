import { useState } from 'react'
import type { FormEvent } from 'react'

import { requestEmailChange } from '@/features/account/api/endpoints'
import { Button } from '@/shared/ui/base/button'
import { Card, CardContent } from '@/shared/ui/base/card'
import { Input } from '@/shared/ui/base/input'
import { Field } from '@/shared/ui/form/field'
import { FormActions } from '@/shared/ui/layout/page'
import { ErrorText, NoticeText } from '@/shared/ui/state'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'
import { MAX_EMAIL_LENGTH } from '@/shared/lib/limits'

/** 새 주소로 확인 링크 요청. 주소는 링크를 연 뒤에 바뀌므로 여기서는 화면의 사용자를 고치지 않음 */
export function EmailForm() {
  const { t } = useI18n()
  const [newEmail, setNewEmail] = useState('')
  const [currentPassword, setCurrentPassword] = useState('')
  // 문구 대신 보낸 주소·원인. 언어를 바꾸면 남아 있던 안내도 새 언어로
  const [sentTo, setSentTo] = useState<string | null>(null)
  const [failure, setFailure] = useState<{ caught: unknown } | null>(null)
  const [pending, setPending] = useState(false)

  async function handleSubmit(event: FormEvent) {
    event.preventDefault()
    setSentTo(null)
    setFailure(null)
    setPending(true)

    try {
      await requestEmailChange({ newEmail, currentPassword })
      setSentTo(newEmail)
      setNewEmail('')
      setCurrentPassword('')
    } catch (caught) {
      // 400 = 같은 주소·형식, 401 = 현재 비밀번호 오류, 429 = 요청 과다
      setFailure({ caught })
    } finally {
      setPending(false)
    }
  }

  return (
    <Card>
      <CardContent>
        <form className="flex flex-col gap-5" onSubmit={handleSubmit}>
          <div className="grid gap-5 sm:grid-cols-2">
            <Field label={t.profile.email.newEmail} htmlFor="new-email">
              <Input
                id="new-email"
                type="email"
                required
                maxLength={MAX_EMAIL_LENGTH}
                autoComplete="email"
                value={newEmail}
                onChange={(event) => {
                  setNewEmail(event.target.value)
                  setSentTo(null)
                }}
              />
            </Field>

            {/* 비밀번호 칸의 id 는 PasswordForm 과 겹치지 않게 */}
            <Field label={t.password.current} htmlFor="email-current-password">
              <Input
                id="email-current-password"
                type="password"
                required
                autoComplete="current-password"
                value={currentPassword}
                onChange={(event) => setCurrentPassword(event.target.value)}
              />
            </Field>
          </div>

          {sentTo !== null && <NoticeText message={t.profile.email.sent(sentTo)} />}
          {failure !== null && <ErrorText message={errorMessage(failure.caught, t, t.profile.email.failed)} />}

          <FormActions>
            <Button type="submit" disabled={pending}>
              {pending ? t.profile.email.submitting : t.profile.email.submit}
            </Button>
          </FormActions>
        </form>
      </CardContent>
    </Card>
  )
}
