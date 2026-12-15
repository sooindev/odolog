import { api } from '@/shared/api/client'
import type { RenewalRequest, RenewalResponse } from '@/features/renewals/api/types'

function base(vehicleId: string) {
  return `/api/vehicles/${vehicleId}/renewals`
}

/** 마감 이른 순. 차에 몇 개 안 되어 페이지 없음 */
export function fetchRenewals(vehicleId: string) {
  return api.get<RenewalResponse[]>(base(vehicleId))
}

export function registerRenewal(vehicleId: string, request: RenewalRequest) {
  return api.post<RenewalResponse>(base(vehicleId), request)
}

export function updateRenewal(vehicleId: string, renewalId: string, request: RenewalRequest) {
  return api.patch<RenewalResponse>(`${base(vehicleId)}/${renewalId}`, request)
}

/** 했음. 반복이면 다음 마감으로, 한 번뿐이면 사라짐 */
export function completeRenewal(vehicleId: string, renewalId: string) {
  return api.post<void>(`${base(vehicleId)}/${renewalId}/complete`)
}

export function deleteRenewal(vehicleId: string, renewalId: string) {
  return api.del(`${base(vehicleId)}/${renewalId}`)
}
