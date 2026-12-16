import { useRef, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { Check } from 'lucide-react'

import { QuickServiceForm } from '@/features/maintenance/components/QuickServiceForm'
import { fetchRecords } from '@/features/maintenance/api/endpoints'
import { fetchFuelSummary } from '@/features/fuel/api/endpoints'
import type { VehicleResponse } from '@/features/vehicles/api/types'
import { Button } from '@/shared/ui/base/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/shared/ui/base/card'
import { useI18n } from '@/shared/i18n/I18nContext'
import { queryKeys } from '@/shared/api/queryKeys'
import { useFocusReturn } from '@/shared/lib/hooks/useFocusReturn'

/** 닫은 안내를 기억하는 키. 기기별 편의라 서버에 두지 않음 */
const HIDDEN_KEY = 'odolog-getting-started-hidden:'

function readHidden(vehicleId: string) {
  try {
    return localStorage.getItem(HIDDEN_KEY + vehicleId) === '1'
  } catch {
    return false
  }
}

type StepKey = 'odometer' | 'services' | 'fuel' | 'efficiency'

/**
 * 타던 차를 등록한 뒤의 첫 단계들. 실제 입력이 곧 안내
 * 완료 여부는 저장된 기록으로 판정(따로 저장하지 않음). 다 끝나면 사라짐
 */
export function GettingStartedCard({
  vehicle,
  onServicesSaved,
}: {
  vehicle: VehicleResponse
  onServicesSaved: () => void
}) {
  const { t, f } = useI18n()
  const [hidden, setHidden] = useState(() => readHidden(vehicle.id))
  const [quickOpen, setQuickOpen] = useState(false)
  // 빠른 정비가 일부 저장된 채 열려 있음. 안내 닫기로 폼이 사라져도 재조회
  const [unreported, setUnreported] = useState(false)
  // 빠른 정비를 닫으면 포커스를 다시 생긴 여는 버튼으로. 단계가 끝나 버튼이 없으면 그대로
  const servicesButtonRef = useRef<HTMLButtonElement>(null)
  useFocusReturn(quickOpen, null, servicesButtonRef)

  // 정비는 건수만 필요해 한 건, 주유는 연비가 나왔는지까지 요약으로. 정비·주유가 바뀌면 캐시 무효화로 재조회(재조회 중에도 직전 값 유지라 깜빡이지 않음)
  const { data } = useQuery({
    queryKey: queryKeys.gettingStarted(vehicle.id),
    queryFn: () =>
      Promise.all([fetchRecords(vehicle.id, 0, null, 1), fetchFuelSummary(vehicle.id)]).then(([records, fuel]) => ({
        services: records.totalElements,
        fuels: fuel.recordCount,
        // 서버가 구간을 하나라도 셌는지. 2건이어도 덜 채움·주유량 모름이면 아직 연비가 없음
        // 뺀 구간도 계산은 된 것, 기준점은 사용자가 일부러 새로 시작한 것
        // 연비·전비 어느 쪽이든. 플러그인은 먼저 나온 쪽으로 완료
        efficiency:
          fuel.averageEfficiency !== null ||
          fuel.excludedSegmentCount + fuel.longSegmentCount > 0 ||
          fuel.resetPointId !== null ||
          fuel.electric.averageEfficiency !== null ||
          fuel.electric.excludedSegmentCount + fuel.electric.longSegmentCount > 0 ||
          fuel.electric.resetPointId !== null,
      })),
  })

  // 불러오기 전·실패 시에는 그리지 않음. 안내가 틀린 상태로 보이는 것보다 안 보이는 편이 낫다
  if (hidden || data === undefined) {
    return null
  }

  const done: Record<StepKey, boolean> = {
    // 등록할 때 필수로 받음. 새 차 0km 도 적은 값이라 완료
    odometer: true,
    services: data.services > 0,
    fuel: data.fuels >= 1,
    efficiency: data.efficiency,
  }
  const order: StepKey[] = ['odometer', 'services', 'fuel', 'efficiency']
  const doneCount = order.filter((key) => done[key]).length

  // 빠른 정비를 연 동안은 남김. 일부 저장 뒤 다 끝난 것으로 읽혀도 폼·실패 문구가 사라지지 않고, 닫을 때 부모가 정비 목록을 다시 읽게
  if (doneCount === order.length && !quickOpen) {
    return null
  }

  // 지금 할 단계 하나만 설명을 펼침. 나머지는 제목만
  const current = order.find((key) => !done[key])

  function hide() {
    try {
      localStorage.setItem(HIDDEN_KEY + vehicle.id, '1')
    } catch {
      // 저장 실패해도 이번 화면에서는 닫힘
    }
    setHidden(true)
    if (unreported) {
      onServicesSaved()
    }
  }

  function goTo(elementId: string) {
    const element = document.getElementById(elementId)
    element?.scrollIntoView({ behavior: 'smooth', block: 'center' })
    element?.focus({ preventScroll: true })
  }

  function action(key: StepKey) {
    const steps = t.vehicles.gettingStarted.steps
    switch (key) {
      case 'odometer':
        return (
          <Button size="sm" variant="secondary" onClick={() => goTo('odometer')}>
            {steps.odometer.action}
          </Button>
        )
      case 'services':
        return quickOpen ? null : (
          <Button ref={servicesButtonRef} size="sm" variant="secondary" onClick={() => setQuickOpen(true)}>
            {steps.services.action}
          </Button>
        )
      case 'fuel':
        return (
          <Button size="sm" variant="secondary" onClick={() => goTo('fuel-section')}>
            {(vehicle.powertrain === 'ELECTRIC' ? steps.chargeFuel : steps.fuel).action}
          </Button>
        )
      default:
        // 연비는 기다리는 단계. 누를 것이 없음
        return null
    }
  }

  return (
    <Card>
      <CardHeader className="flex flex-row items-start justify-between gap-4">
        <div className="flex min-w-0 flex-col gap-1.5">
          <CardTitle>{t.vehicles.gettingStarted.title}</CardTitle>
          <CardDescription>{t.vehicles.gettingStarted.description}</CardDescription>
        </div>
        <Button size="sm" variant="ghost" className="shrink-0" onClick={hide}>
          {t.vehicles.gettingStarted.hide}
        </Button>
      </CardHeader>

      <CardContent className="flex flex-col gap-5">
        <p className="text-caption tabular-nums text-muted-foreground">
          {t.vehicles.gettingStarted.progress(f.count(doneCount), f.count(order.length))}
        </p>

        <ol className="divide-y divide-border">
          {order.map((key, index) => {
            // 전기차는 주유·연비 단계를 충전·전비 문구로
            const steps = t.vehicles.gettingStarted.steps
            const step =
              vehicle.powertrain !== 'ELECTRIC'
                ? steps[key]
                : key === 'fuel'
                  ? steps.chargeFuel
                  : key === 'efficiency'
                    ? steps.chargeEfficiency
                    : steps[key]
            const isCurrent = key === current
            // 빠른 정비를 연 채 일부가 저장돼 다시 읽히면 이 단계가 끝난 것으로 바뀜. 폼·실패 문구가 사라지지 않게 열린 동안은 펼침
            const expanded = isCurrent || (key === 'services' && quickOpen)

            return (
              <li key={key} className="flex gap-4 py-4 first:pt-0 last:pb-0">
                {/* 끝난 단계는 체크, 남은 단계는 번호. 색이 아니라 모양으로 구분 */}
                <span
                  aria-hidden="true"
                  className={`flex size-6 shrink-0 items-center justify-center rounded-full border text-unit tabular-nums ${
                    done[key] ? 'border-border text-muted-foreground' : 'border-strong/30 text-strong'
                  }`}
                >
                  {done[key] ? <Check className="size-3.5" /> : index + 1}
                </span>

                <div className="flex min-w-0 flex-1 flex-col gap-2">
                  <p className={`text-body ${done[key] ? 'text-muted-foreground' : 'font-medium text-strong'}`}>
                    {step.title}
                    {done[key] && <span className="sr-only"> · {t.vehicles.gettingStarted.done}</span>}
                  </p>

                  {expanded && (
                    <>
                      <p className="text-caption leading-relaxed text-muted-foreground">{step.body}</p>
                      <div>{action(key)}</div>

                      {key === 'services' && quickOpen && (
                        // 펼침 연출. 닫을 때는 없음
                        <div className="form-open">
                          <div>
                            <QuickServiceForm
                              vehicleId={vehicle.id}
                              currentOdometer={vehicle.odometer}
                              onSaved={() => {
                                setQuickOpen(false)
                                setUnreported(false)
                                onServicesSaved()
                              }}
                              onRecordSaved={() => setUnreported(true)}
                              onCancel={() => setQuickOpen(false)}
                            />
                          </div>
                        </div>
                      )}
                    </>
                  )}
                </div>
              </li>
            )
          })}
        </ol>
      </CardContent>
    </Card>
  )
}
