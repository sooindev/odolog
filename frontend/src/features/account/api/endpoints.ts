import { api } from '@/shared/api/client'
import type {
  AccountExport,
  AccountRestoreResult,
  ChangePasswordRequest,
  EmailChangeRequest,
  UpdateProfileRequest,
} from '@/features/account/api/types'
import type { UserResponse } from '@/features/auth/api/types'

/** 계정 화면의 엔드포인트. 세션을 바꾸는 것(로그인·로그아웃·탈퇴)은 auth */

export function updateProfile(request: UpdateProfileRequest) {
  return api.patch<UserResponse>('/api/users/me', request)
}

// 204. 세션 유지
export function changePassword(request: ChangePasswordRequest) {
  return api.patch<void>('/api/users/me/password', request)
}

// 204. 새 주소가 가입돼 있든 아니든 같은 응답. 링크를 열어야 바뀜
export function requestEmailChange(request: EmailChangeRequest) {
  return api.post<void>('/api/users/me/email-change', request)
}

/** 기록 내보내기. 파일 생성은 화면 담당 */
export function exportAccount() {
  return api.get<AccountExport>('/api/users/me/export')
}

/** 내보낸 파일 복원. 사용자 정보는 서버가 무시. 만든 정비 종류가 빠지면 그 기록이 이름 없는 기타로 들어감 */
export function restoreAccount(file: Pick<AccountExport, 'vehicles' | 'customServiceTypes'>) {
  return api.post<AccountRestoreResult>('/api/users/me/restore', {
    vehicles: file.vehicles,
    customServiceTypes: file.customServiceTypes,
  })
}
