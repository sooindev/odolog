import type { I18nValue } from '@/shared/i18n/I18nContext'
import type { RenewalKind } from '@/features/renewals/api/types'

/** 기타는 붙인 이름, 나머지는 종류(이름이 있으면 뒤에) */
export function renewalName(renewal: { kind: RenewalKind; name: string | null }, { t }: I18nValue) {
  if (renewal.kind === 'OTHER' && renewal.name !== null) return renewal.name
  return renewal.name === null ? t.renewalKinds[renewal.kind] : `${t.renewalKinds[renewal.kind]} · ${renewal.name}`
}

/** 남은(지난) 날. 마감일 당일은 오늘 마감 */
export function describeRemaining(days: number, { t, f }: I18nValue) {
  if (days === 0) return t.renewals.dueToday
  return days > 0 ? t.renewals.daysLeft(f.count(days)) : t.renewals.daysOver(f.count(-days))
}
