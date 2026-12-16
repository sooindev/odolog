import { Camera } from 'lucide-react'

import { useI18n } from '@/shared/i18n/I18nContext'
import { cn } from '@/shared/ui/cn'

/** 목록 행의 사진 표시. 없으면 아무것도 그리지 않음 */
export function PhotoBadge({ count, className }: { count: number | undefined; className?: string }) {
  const { t, f } = useI18n()
  if (count === undefined || count === 0) {
    return null
  }
  return (
    <span
      className={cn('inline-flex shrink-0 items-center gap-1 text-caption tabular-nums text-muted-foreground', className)}
      aria-label={t.photos.count(f.count(count))}
      title={t.photos.count(f.count(count))}
    >
      <Camera className="size-3.5" aria-hidden="true" />
      <span aria-hidden="true">{f.count(count).text}</span>
    </span>
  )
}
