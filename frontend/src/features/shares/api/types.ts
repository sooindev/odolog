/** 백엔드 share DTO 대응. 백엔드 변경 시 함께 수정 */

export interface VehicleShareResponse {
  members: ShareMember[]
  invitations: ShareInvitation[]
  /** 함께 쓰는 사람 + 보낸 초대의 상한 */
  limit: number
}

export interface ShareMember {
  /** 공개 id. 내보내기 주소용 */
  id: string
  nickname: string
  email: string
}

export interface ShareInvitation {
  id: string
  email: string
  /** 'YYYY-MM-DDTHH:mm:ss' 서버 시각 */
  expiresAt: string
}

export interface InvitationPreviewResponse {
  manufacturer: string
  modelName: string
  plateNumber: string
  ownerNickname: string
  /** 내 차의 링크를 연 경우 */
  mine: boolean
  /** 이미 함께 쓰는 차 */
  alreadyMember: boolean
}

/** 수락 응답. 차량 기능을 import 하지 않으려고 필요한 칸만 */
export interface AcceptedVehicle {
  id: string
}
