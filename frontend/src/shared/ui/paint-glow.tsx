import { isPaintColor, paintVar } from '@/shared/lib/paint'

/** 여럿이면 셋까지 나란히. 겹친 빛은 더해지므로 하나씩 옅게 */
const POSITIONS: Record<number, string[]> = {
  1: ['50%'],
  2: ['20%', '80%'],
  3: ['12%', '50%', '88%'],
}

/**
 * 화면 위쪽에 번지는 차 색 빛(DESIGN 3 의 예외)
 * 위치의 기준은 문서 맨 위 — 조상에 position·transform 을 두면 그 상자 기준으로 옮겨감
 * 내용과 함께 스크롤해 헤더 캡슐 유리 밑을 지나감
 */
export function PaintGlow({ colors }: { colors: (string | null)[] }) {
  const shown = colors.filter(isPaintColor).slice(0, 3)
  if (shown.length === 0) return null

  const positions = POSITIONS[shown.length]
  // 세기는 색 토큰에 담김(색마다 다름). 겹치는 빛은 더해지므로 여럿이면 하나씩 70%
  const strength = shown.length > 1 ? 'calc(var(--paint-scale) * 0.7)' : 'var(--paint-scale)'
  // 넓은 화면에서 화면 전체가 물들지 않게 폭 상한. min() 안에 % 를 쓰면 크롬이 그라데이션째 버림
  const size = shown.length > 1 ? 'min(60vw, 40rem) 100%' : 'min(75vw, 48rem) 100%'
  const background = shown
    .map(
      (color, index) =>
        `radial-gradient(${size} at ${positions[index]} 0%, color-mix(in srgb, ${paintVar(color)} ${strength}, transparent), transparent)`,
    )
    .join(', ')

  return (
    <div
      aria-hidden="true"
      className="paint-glow pointer-events-none absolute inset-x-0 top-0 -z-10 h-[35rem]"
      style={{ background }}
    />
  )
}
