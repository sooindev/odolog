import { Globe } from 'lucide-react'

import { useI18n } from '@/shared/i18n/I18nContext'
import { cn } from '@/shared/ui/cn'

/**
 * 로그인 전 헤더의 언어 버튼. 지구본 + 지금 언어, 두 언어뿐이라 누르면 다른 쪽으로
 * 이름표는 두 언어를 함께 적음. 지금 언어를 못 읽는 사람도 찾게
 * 로그인하면 계정 설정(내 정보)이 정하므로 헤더에서 뺌
 */
export function LanguageToggle({ className }: { className?: string }) {
  const { language, t, chooseLanguage } = useI18n()
  const current = t.header.language

  return (
    <button
      type="button"
      aria-label={`${current.label}: ${current.name}`}
      title={current.label}
      onClick={() => chooseLanguage(language === 'KO' ? 'EN' : 'KO')}
      className={cn(
        // 테마 버튼과 같은 36px 높이의 알약. 폰은 짧은 표기, 넓은 화면은 언어 이름
        'glass press flex h-9 items-center gap-1.5 rounded-full border border-border bg-glass-control px-2.5 text-caption font-medium text-foreground shadow-glass outline-none hover:bg-glass-control-hover hover:text-strong focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 focus-visible:ring-offset-background sm:px-3.5',
        className,
      )}
    >
      <Globe className="size-3.5 shrink-0 text-muted-foreground" strokeWidth={2} aria-hidden="true" />
      <span className="sm:hidden">{current.short}</span>
      <span className="hidden sm:inline">{current.name}</span>
    </button>
  )
}
