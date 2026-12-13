import { createContext, use } from 'react'

export interface ConfirmOptions {
  /** 확인 버튼 글자. 없으면 '확인' */
  confirmLabel?: string
  /** 되돌릴 수 없는 동작. 확인 버튼이 빨간 글자, 첫 포커스는 취소 */
  destructive?: boolean
}

export interface DialogValue {
  /** 확인 창. 확인이면 true, 취소·Esc·바깥 누름이면 false */
  confirm: (message: string, options?: ConfirmOptions) => Promise<boolean>
  /** 알림 창. 확인을 누르면 끝남 */
  alert: (message: string) => Promise<void>
}

export const DialogContext = createContext<DialogValue | null>(null)

/** 앱 안의 확인·알림 창. 브라우저 기본 창(window.confirm)은 디자인 밖이라 쓰지 않음 */
export function useDialog() {
  const value = use(DialogContext)
  if (value === null) {
    throw new Error('useDialog 는 DialogProvider 안에서만 쓴다')
  }
  return value
}
