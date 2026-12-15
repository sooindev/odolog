/** 백엔드 renewal DTO 대응. 백엔드 변경 시 함께 수정 */

/** 백엔드 enum 과 같은 순서 */
export const RENEWAL_KINDS = ['INSPECTION', 'INSURANCE', 'TAX', 'OTHER'] as const

export type RenewalKind = (typeof RENEWAL_KINDS)[number]

/** 등록·수정 공용. 수정도 전체 교체라 칸 넷을 늘 함께 */
export interface RenewalRequest {
  kind: RenewalKind
  /** 기타는 필수. 나머지는 빈 문자열이면 없음 */
  name: string | null
  /** YYYY-MM-DD */
  dueDate: string
  /** null 이면 한 번뿐 */
  repeatMonths: number | null
}

export interface RenewalResponse {
  /** 공개 id(12자) */
  id: string
  kind: RenewalKind
  name: string | null
  /** YYYY-MM-DD */
  dueDate: string
  repeatMonths: number | null
  /** 마감일 다음 날부터. 서버 판정 */
  overdue: boolean
  /** 한 달 안(짧은 주기는 마지막 1/5). 서버 판정 */
  dueSoon: boolean
  /** 지났으면 음수 */
  remainingDays: number
}
