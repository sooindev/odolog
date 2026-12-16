// 입력값 상한. 백엔드 InputLimits 와 같은 숫자(의도한 중복)
// 한쪽만 고치면 화면은 되는데 저장은 안 되는 상태

import type { Messages } from '@/shared/i18n/messages/ko'

/** 주행거리 상한(km) */
export const MAX_ODOMETER = 2_000_000

/** 금액 상한(통화의 최소 단위). 원화 20억, 달러 2천만. 서버 금액 칸이 INT */
export const MAX_AMOUNT = 2_000_000_000

/** 주유량 상한(L). 서버 InputLimits.MAX_LITERS 와 같은 값 */
export const MAX_LITERS = 9999.99

/** 충전량 상한(kWh). 서버 InputLimits.MAX_KWH */
export const MAX_KWH = 9999.99

/** 비밀번호 상한(UTF-8 바이트). BCrypt 한계 */
export const MAX_PASSWORD_BYTES = 72

/** 글자 수 상한. 백엔드 DTO 의 @Size 와 같은 값 */
export const MAX_EMAIL_LENGTH = 100
export const MAX_NICKNAME_LENGTH = 30
export const MAX_PLATE_LENGTH = 20
export const MAX_MANUFACTURER_LENGTH = 50
export const MAX_MODEL_NAME_LENGTH = 100
export const MAX_MEMO_LENGTH = 255

/** 영수증 사진. 백엔드 InputLimits.MAX_PHOTO_BYTES·MAX_PHOTOS_PER_RECORD */
export const MAX_PHOTO_BYTES = 2 * 1024 * 1024
export const MAX_PHOTOS_PER_RECORD = 3

/** 차량별 정비 주기 상한. 백엔드 InputLimits.MAX_INTERVAL_KM·MAX_INTERVAL_MONTHS */
export const MAX_INTERVAL_KM = 500_000
export const MAX_INTERVAL_MONTHS = 120

/** 만든 정비 종류 이름. 백엔드 InputLimits.MAX_SERVICE_TYPE_NAME */
export const MAX_SERVICE_TYPE_NAME_LENGTH = 50

/** 날짜로 돌아오는 일. 백엔드 InputLimits.MAX_RENEWAL_NAME·MAX_DUE_YEARS_AHEAD */
export const MAX_RENEWAL_NAME_LENGTH = 50
export const MAX_DUE_YEARS_AHEAD = 30

/** 기록 날짜 하한. 백엔드 InputLimits.MIN_RECORD_DATE */
export const MIN_RECORD_DATE = '1900-01-01'

/** 요청 본문 상한(바이트). 백엔드 InputLimits.MAX_BODY_BYTES 와 같은 값. 넘으면 보내기 전에 안내 */
export const MAX_BODY_BYTES = 10 * 1024 * 1024

/** UTF-8 바이트 길이. maxLength 는 글자 수라 한글 72바이트 판정 불가 */
export function utf8Length(value: string) {
  return new TextEncoder().encode(value).length
}

/** 비밀번호 도움말. 초과 시 바이트 수까지 */
export function passwordHint(value: string, t: Messages) {
  const bytes = utf8Length(value)

  return bytes > MAX_PASSWORD_BYTES ? t.password.tooLong(MAX_PASSWORD_BYTES, bytes) : t.password.hint
}
