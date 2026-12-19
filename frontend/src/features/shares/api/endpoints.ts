import { api } from '@/shared/api/client'
import type {
  AcceptedVehicle,
  InvitationPreviewResponse,
  VehicleShareResponse,
} from '@/features/shares/api/types'

/** 차량 공유 엔드포인트. 관리는 주인만, 수락·그만두기는 받은 사람 */

const basePath = (vehicleId: string) => `/api/vehicles/${vehicleId}/shares`

export function fetchShares(vehicleId: string) {
  return api.get<VehicleShareResponse>(basePath(vehicleId))
}

/** 가입된 주소든 아니든 204 */
export function inviteToShare(vehicleId: string, email: string) {
  return api.post<void>(`${basePath(vehicleId)}/invitations`, { email })
}

export function cancelInvitation(vehicleId: string, invitationId: string) {
  return api.del(`${basePath(vehicleId)}/invitations/${invitationId}`)
}

export function removeMember(vehicleId: string, memberId: string) {
  return api.del(`${basePath(vehicleId)}/members/${memberId}`)
}

export function leaveShare(vehicleId: string) {
  return api.del(`${basePath(vehicleId)}/me`)
}

/** 토큰은 URL 이 아니라 본문으로(주소는 로그에 남음) */
export function previewInvitation(token: string) {
  return api.post<InvitationPreviewResponse>('/api/vehicle-invitations/preview', { token })
}

export function acceptInvitation(token: string) {
  return api.post<AcceptedVehicle>('/api/vehicle-invitations/accept', { token })
}
