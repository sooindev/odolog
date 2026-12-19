import { ChevronDown, Globe } from 'lucide-react'

import { LANGUAGE_TRIGGER_CLASS } from '@/app/layout/languageTriggerClass'
import { useI18n } from '@/shared/i18n/I18nContext'
import { cn } from '@/shared/ui/cn'

/** 버튼 안쪽. 지구본 + 지금 언어 이름(넓은 화면만) */
export function LanguageTriggerContent() {
  const { t, language } = useI18n()

  return (
    <>
      <Globe className="size-4 shrink-0 sm:size-3.5 sm:text-muted-foreground" strokeWidth={2} aria-hidden="true" />
      <span className="hidden sm:inline">{t.languages[language]}</span>
      <ChevronDown className="hidden size-3.5 shrink-0 text-muted-foreground sm:block" strokeWidth={2} aria-hidden="true" />
    </>
  )
}

/**
 * 메뉴 조각(팝업 위치 계산 라이브러리 포함)을 받기 전의 같은 모양 버튼
 * 첫 화면 번들에서 메뉴를 빼려고. 받는 동안·못 받았을 때 이 자리에 남음
 */
export function LanguageMenuPlaceholder({ className }: { className?: string }) {
  const { t, language } = useI18n()

  return (
    <button
      type="button"
      aria-label={`${t.header.language}: ${t.languages[language]}`}
      aria-disabled="true"
      title={t.header.language}
      className={cn(LANGUAGE_TRIGGER_CLASS, className)}
    >
      <LanguageTriggerContent />
    </button>
  )
}
