/** 백엔드 photo DTO 대응. 백엔드 변경 시 함께 수정 */

/** 사진이 붙는 기록 종류. 각 기록 API 의 경로 조각과 같음 */
export type PhotoTarget = 'maintenance-records' | 'fuel-records' | 'expenses'

export interface RecordPhoto {
  /** 사진의 공개 id */
  id: string
  /** 붙은 기록(정비·주유·지출)의 공개 id */
  recordId: string
}
