import { api } from '@/shared/api/client'
import type {
  EmailChangeConfirmRequest,
  PasswordResetConfirmRequest,
  PasswordResetRequest,
  LoginRequest,
  SignUpRequest,
  SignUpVerificationRequest,
  UserResponse,
  WithdrawRequest,
} from '@/features/auth/api/types'

/** 회원 관련 엔드포인트 */

/** 앱 기동 시 세션 복구용. 401 이 정상 응답 */
export function fetchMe() {
  return api.get<UserResponse>('/api/users/me')
}

// 204. 가입 여부와 무관. 이미 가입된 주소면 서버가 그 주소로 안내 메일만
export function requestSignUpVerification(request: SignUpVerificationRequest) {
  return api.post<void>('/api/users/signup-verification', request)
}

/** 링크의 토큰으로 가입 완료. 서버가 세션까지 만듦 */
export function signUp(request: SignUpRequest) {
  return api.post<UserResponse>('/api/users', request)
}

export function login(request: LoginRequest) {
  return api.post<UserResponse>('/api/users/login', request)
}

export function logout() {
  return api.post<void>('/api/users/logout')
}

// 204. 서버가 세션까지 종료
export function withdraw(request: WithdrawRequest) {
  return api.del<void>('/api/users/me', request)
}

// 204. 가입 여부와 무관
export function requestPasswordReset(request: PasswordResetRequest) {
  return api.post<void>('/api/users/password-reset', request)
}

// 204. 성공 시 토큰 즉시 만료
export function confirmPasswordReset(request: PasswordResetConfirmRequest) {
  return api.patch<void>('/api/users/password-reset', request)
}

// 204. 로그인과 무관. 서버가 그 사용자의 다른 세션을 끊음(지금 세션은 남김)
export function confirmEmailChange(request: EmailChangeConfirmRequest) {
  return api.post<void>('/api/users/email-change/confirm', request)
}

/** 알림 메일의 수신 거부. 로그인 무관, 없는 토큰도 204 */
export function unsubscribeReminder(token: string) {
  return api.post<void>('/api/reminders/unsubscribe', { token })
}
