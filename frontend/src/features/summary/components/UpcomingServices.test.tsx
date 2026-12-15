import { cleanup, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, describe, expect, it } from 'vitest'

import { UpcomingServices } from '@/features/summary/components/UpcomingServices'
import type { HomeData, UpcomingService } from '@/features/summary/api/types'
import { renderWithProviders } from '@/shared/lib/renderWithProviders'

function item(overrides: Partial<UpcomingService>): UpcomingService {
  return {
    vehicleId: 'V1',
    vehicleName: '기아 카니발',
    type: 'ENGINE_OIL',
    overdue: false,
    dueSoon: false,
    remainingKm: 2300,
    remainingDays: 95,
    nextOdometer: 50000,
    nextDate: '2027-03-20',
    estimatedDate: null,
    estimatedDays: null,
    ...overrides,
  }
}

function home(upcoming: UpcomingService[], upcomingTotal = upcoming.length): HomeData {
  return {
    vehicleCount: 1, totalOdometer: 0, recordCount: 0, currency: 'KRW', otherCurrencyRecordCount: 0,
    totalCost: 0, maintenanceCost: 0, fuelCost: 0, expenseCost: 0, monthly: [], byType: [], byExpenseCategory: [], recent: [],
    vehicles: [{
      id: 'V1', plateNumber: '12가3456', manufacturer: '기아', modelName: '카니발', color: null, odometer: 47700,
      maintenanceCount: 1, lastServiceDate: null, averageEfficiency: null, overdueServiceCount: 0, dueSoonServiceCount: 0,
    }],
    upcoming,
    upcomingTotal,
  }
}

function render(data: HomeData) {
  renderWithProviders(<MemoryRouter><UpcomingServices data={data} /></MemoryRouter>)
}

describe('UpcomingServices', () => {
  afterEach(cleanup)

  it('남은 주행거리와 기간을 함께, 지난 것은 지난 기준만 말한다', () => {
    render(home([
      item({ type: 'BRAKE_PAD', overdue: true, remainingKm: 1200, remainingDays: -40 }),
      item({ dueSoon: true, remainingKm: 500, remainingDays: 10 }),
      item({ type: 'WIPER', remainingKm: null, remainingDays: 200, nextOdometer: null }),
    ]))

    expect(screen.getByText('6주 지남')).toBeTruthy()
    expect(screen.getByText('500km 또는 10일 남음')).toBeTruthy()
    expect(screen.getByText('7개월 남음')).toBeTruthy()
    // 행을 누르면 그 차량으로
    expect(screen.getAllByRole('link')[0].getAttribute('href')).toBe('/vehicles/V1')
  })

  it('주행거리 기준의 예상 날을 다음 시점 옆에 붙인다', () => {
    render(home([
      item({ type: 'TIMING_BELT', remainingKm: 2000, remainingDays: null, nextOdometer: 49700, nextDate: null,
        estimatedDate: '2026-11-10', estimatedDays: 40 }),
    ]))

    expect(screen.getByText(/다음 49,700km · 예상 2026\. 11\. 10\./)).toBeTruthy()
    // 오른쪽 남은 양은 판정 기준(거리)만
    expect(screen.getByText('2,000km 남음')).toBeTruthy()
  })

  it('다섯 건 밖의 수를 밝히고, 비었으면 정비를 적으러 가는 길을 준다', () => {
    render(home([item({})], 7))
    expect(screen.getByText('그 밖의 6건은 차량 화면의 다음 정비 시점에 있습니다.')).toBeTruthy()
    cleanup()

    render(home([]))
    expect(screen.getByText('정비 적으러 가기')).toBeTruthy()
  })
})
