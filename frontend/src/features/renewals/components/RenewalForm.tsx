import { useState } from 'react'
import type { FormEvent } from 'react'

import { Button } from '@/shared/ui/base/button'
import { Field } from '@/shared/ui/form/field'
import { Input } from '@/shared/ui/base/input'
import { DateInput } from '@/shared/ui/form/date-input'
import { controlClassName } from '@/shared/ui/form/control'
import { FormActions } from '@/shared/ui/layout/page'
import { ErrorText } from '@/shared/ui/state'
import { useI18n } from '@/shared/i18n/I18nContext'
import { errorMessage } from '@/shared/i18n/errorMessage'
import { todayString } from '@/shared/lib/format'
import { MAX_DUE_YEARS_AHEAD, MAX_INTERVAL_MONTHS, MAX_RENEWAL_NAME_LENGTH } from '@/shared/lib/limits'
import { registerRenewal, updateRenewal } from '@/features/renewals/api/endpoints'
import { RENEWAL_KINDS } from '@/features/renewals/api/types'
import type { RenewalKind, RenewalResponse } from '@/features/renewals/api/types'

/** 종류별 흔한 반복. 등록 폼에서 종류를 고를 때만 채움(직접 고친 값은 그대로) */
const DEFAULT_REPEAT: Record<RenewalKind, string> = {
  INSPECTION: '24',
  INSURANCE: '12',
  TAX: '12',
  OTHER: '',
}

/** 등록·수정 겸용. renewal 이 null 이면 등록. 수정도 칸 넷을 통째로 보냄 */
export function RenewalForm({
  vehicleId,
  renewal,
  onSaved,
  onCancel,
}: {
  vehicleId: string
  renewal: RenewalResponse | null
  onSaved: () => void
  onCancel: () => void
}) {
  const { t, timeZone } = useI18n()

  const [kind, setKind] = useState<RenewalKind>(renewal?.kind ?? 'INSURANCE')
  const [name, setName] = useState(renewal?.name ?? '')
  const [dueDate, setDueDate] = useState(renewal?.dueDate ?? todayString(timeZone))
  const [repeat, setRepeat] = useState(
    renewal === null ? DEFAULT_REPEAT.INSURANCE : renewal.repeatMonths === null ? '' : String(renewal.repeatMonths),
  )
  // 반복 칸을 손댔으면 종류를 바꿔도 덮어쓰지 않음
  const [repeatTouched, setRepeatTouched] = useState(renewal !== null)
  const [error, setError] = useState<string | null>(null)
  const [pending, setPending] = useState(false)

  function changeKind(next: RenewalKind) {
    setKind(next)
    if (!repeatTouched) setRepeat(DEFAULT_REPEAT[next])
  }

  async function handleSubmit(event: FormEvent) {
    event.preventDefault()
    setError(null)
    setPending(true)
    const request = {
      kind,
      name: name.trim() === '' ? null : name,
      dueDate,
      repeatMonths: repeat === '' ? null : Number(repeat),
    }

    try {
      if (renewal === null) {
        await registerRenewal(vehicleId, request)
      } else {
        await updateRenewal(vehicleId, renewal.id, request)
      }
      onSaved()
    } catch (caught) {
      setError(errorMessage(caught, t, t.renewals.form.failed))
      setPending(false)
    }
  }

  return (
    <form className="flex flex-col gap-5" onSubmit={handleSubmit}>
      <div className="grid gap-5 sm:grid-cols-2">
        <Field label={t.renewals.form.kind} htmlFor="renewal-kind">
          <select
            id="renewal-kind"
            className={controlClassName}
            value={kind}
            onChange={(event) => changeKind(event.target.value as RenewalKind)}
          >
            {RENEWAL_KINDS.map((value) => (
              <option key={value} value={value}>
                {t.renewalKinds[value]}
              </option>
            ))}
          </select>
        </Field>

        <Field label={t.renewals.form.dueDate} htmlFor="renewal-due">
          <DateInput id="renewal-due" required value={dueDate} onChange={setDueDate} yearsAhead={MAX_DUE_YEARS_AHEAD} />
        </Field>
      </div>

      <div className="grid gap-5 sm:grid-cols-2">
        {/* 기타만 필수. 나머지는 보험사 이름 같은 덧붙임 */}
        <Field label={t.renewals.form.name} htmlFor="renewal-name" hint={kind === 'OTHER' ? undefined : t.common.optional}>
          <Input
            id="renewal-name"
            required={kind === 'OTHER'}
            maxLength={MAX_RENEWAL_NAME_LENGTH}
            placeholder={t.renewals.form.namePlaceholder}
            value={name}
            onChange={(event) => setName(event.target.value)}
          />
        </Field>

        <Field label={t.renewals.form.repeat} htmlFor="renewal-repeat" hint={t.renewals.form.repeatHint}>
          <Input
            id="renewal-repeat"
            type="number"
            min={1}
            max={MAX_INTERVAL_MONTHS}
            className="tabular-nums"
            value={repeat}
            onChange={(event) => {
              setRepeatTouched(true)
              setRepeat(event.target.value)
            }}
          />
        </Field>
      </div>

      {error !== null && <ErrorText message={error} />}

      <FormActions>
        <Button type="submit" disabled={pending}>
          {pending ? t.common.saving : renewal === null ? t.common.register : t.common.save}
        </Button>
        <Button type="button" variant="ghost" onClick={onCancel}>
          {t.common.cancel}
        </Button>
      </FormActions>
    </form>
  )
}
