import type { Messages } from '@/shared/i18n/messages/ko'
import type { ServiceType, TypeChoice } from '@/features/maintenance/api/types'

// 컴포넌트 파일에서 값을 내보내면 핫 리로드가 깨져 따로 둠

/** 화면 이름. 만든 종류면 그 이름, 아니면 사전의 종류 이름 */
export function serviceTypeName(t: Messages, type: ServiceType, customTypeName: string | null | undefined) {
  return customTypeName ?? t.serviceTypes[type]
}

/** 기록·다음 정비의 종류 → 선택값 */
export function choiceOf(type: ServiceType, customTypeId: string | null | undefined): TypeChoice {
  return customTypeId == null ? type : `custom:${customTypeId}`
}

/** 선택값 → 서버에 보낼 종류·만든 종류 */
export function splitChoice(choice: TypeChoice): { type: ServiceType; customTypeId?: string } {
  return choice.startsWith('custom:')
    ? { type: 'OTHER', customTypeId: choice.slice('custom:'.length) }
    : { type: choice as ServiceType }
}
