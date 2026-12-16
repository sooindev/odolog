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
/** seenDueDate: 화면이 본 마감일. 그사이 넘어갔으면 409. 연타·재시도가 두 주기를 넘기지 않게 */
export function completeRenewal(vehicleId: string, renewalId: string, seenDueDate: string) {
  return api.post<void>(`${base(vehicleId)}/${renewalId}/complete?dueDate=${encodeURIComponent(seenDueDate)}`)
}

export function deleteRenewal(vehicleId: string, renewalId: string) {
  return api.del(`${base(vehicleId)}/${renewalId}`)
}
