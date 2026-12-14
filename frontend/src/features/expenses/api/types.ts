/** 백엔드 expense DTO 대응. 백엔드 변경 시 함께 수정 */

/** 백엔드 enum 과 같은 순서. 정기적으로 내는 것 → 운행하며 드는 것 */
export const EXPENSE_CATEGORIES = [
  'INSURANCE',
  'TAX',
  'INSPECTION',
  'FINANCE',
  'PARKING',
  'TOLL',
  'WASH',
  'FINE',
  'ACCESSORY',
  'OTHER',
] as const

export type ExpenseCategory = (typeof EXPENSE_CATEGORIES)[number]

export interface ExpenseRegisterRequest {
  category: ExpenseCategory
  /** 통화의 최소 단위. 지출은 금액이 곧 기록이라 필수 */
  amount: number
  /** YYYY-MM-DD */
  expenseDate: string
  memo?: string
}

/** 보낸 칸만 바꿈. 메모는 빈 문자열이 비움 */
export interface ExpenseUpdateRequest {
  category?: ExpenseCategory
  amount?: number
  expenseDate?: string
  memo?: string
}

export interface ExpenseResponse {
  /** 공개 id(12자) */
  id: string
  category: ExpenseCategory
  amount: number
  /** ISO 4217. 기록할 때의 사용자 통화 */
  currency: string
  /** YYYY-MM-DD */
  expenseDate: string
  memo: string | null
}
