import { Link } from 'react-router'

import { useI18n } from '@/shared/i18n/I18nContext'
import { ThemeToggle } from '@/shared/theme/ThemeToggle'

/** 모든 화면 맨 아래. 약관·개인정보처리방침은 어디서든 한 번에 닿아야 함 */
export function Footer() {
  const { t } = useI18n()

  return (
    <footer className="border-t border-border">
      <div className="mx-auto flex max-w-[76rem] flex-wrap items-center gap-x-5 gap-y-4 px-5 py-8 pb-[calc(2rem+env(safe-area-inset-bottom))] text-caption text-muted-foreground sm:px-8 lg:px-10">
        <span>{t.app.name}</span>
        <Link to="/privacy" className="transition-opacity duration-200 ease-apple hover:opacity-70">
          {t.footer.privacy}
        </Link>
        <Link to="/terms" className="transition-opacity duration-200 ease-apple hover:opacity-70">
          {t.footer.terms}
        </Link>
        {/*
          좁은 화면의 화면 모드 토글. 헤더에는 자리가 없어 숨겼으므로 여기서. 로그인 전 화면에도 있어야 함
          넓은 화면은 헤더에 있어 숨김. 320px 한국어는 한 줄에 안 들어가 다음 줄로(flex-wrap)
        */}
        <ThemeToggle className="ml-auto shrink-0 sm:hidden" />
      </div>
    </footer>
  )
}
