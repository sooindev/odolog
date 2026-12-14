/** 차체 색 이름(서버 VehicleColor). 순서가 고르는 칸의 순서 */
export const PAINT_COLORS = [
  'WHITE',
  'SILVER',
  'GRAY',
  'BLACK',
  'RED',
  'BLUE',
  'GREEN',
  'YELLOW',
  'ORANGE',
  'BROWN',
] as const

export type PaintColor = (typeof PAINT_COLORS)[number]

/** 모르는 값(새 서버의 새 색)·null 은 빛 없음 */
export function isPaintColor(value: string | null | undefined): value is PaintColor {
  return PAINT_COLORS.includes(value as PaintColor)
}

/** 빛 색. 값은 index.css 의 --paint-* (테마마다 다르고 세기까지 담음) */
export function paintVar(color: PaintColor): string {
  return `var(--paint-${color.toLowerCase()})`
}

/** 견본 색. 실제 차 색이라 불투명·테마 무관(--swatch-*) */
export function swatchVar(color: PaintColor): string {
  return `var(--swatch-${color.toLowerCase()})`
}
