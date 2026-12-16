import { useQuery } from '@tanstack/react-query'

import { queryKeys } from '@/shared/api/queryKeys'
import { fetchPhotos } from '@/features/photos/api/endpoints'

/** 기록 id → 사진 수. 목록 행의 표시용. 세 카드가 같은 조회 하나를 나눠 씀 */
export function usePhotoCounts(vehicleId: string) {
  const { data } = useQuery({ queryKey: queryKeys.photos(vehicleId), queryFn: () => fetchPhotos(vehicleId) })
  const counts = new Map<string, number>()
  for (const photo of data ?? []) {
    counts.set(photo.recordId, (counts.get(photo.recordId) ?? 0) + 1)
  }
  return counts
}
