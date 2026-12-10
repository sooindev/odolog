import { renderHook } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

import type { PageResponse } from '@/shared/api/types'
import { useShownPage } from '@/shared/lib/hooks/useShownPage'

function pageOf(page: number, items: string[], totalPages: number): PageResponse<string> {
  return { items, page, size: 10, totalElements: items.length + page * 10, totalPages, hasNext: page < totalPages - 1 }
}

type Props = { page: number; data: PageResponse<string> | undefined; isError: boolean; error: unknown }

function render(initial: Props, setPage: (next: unknown) => void) {
  return renderHook(
    (props: Props) =>
      useShownPage({ ...props, setPage, isPlaceholderData: false, refetch: () => {} }),
    { initialProps: initial },
  )
}

describe('useShownPage', () => {
  it('옮긴 쪽을 못 받으면 받아 둔 쪽으로 되돌린다', () => {
    const setPage = vi.fn()
    const { rerender } = render({ page: 1, data: pageOf(1, ['a'], 3), isError: false, error: null }, setPage)

    rerender({ page: 2, data: undefined, isError: true, error: new Error('500') })

    expect(setPage).toHaveBeenCalledWith(1)
  })

  it('받아 둔 쪽이 범위 밖의 빈 쪽이면 되돌리지 않는다. 앞 쪽과 끝없이 오가지 않게', () => {
    const setPage = vi.fn()
    // 마지막 쪽을 다 지운 뒤 다시 읽은 빈 쪽
    const { rerender, result } = render({ page: 2, data: pageOf(2, [], 2), isError: false, error: null }, setPage)

    // usePageInRange 가 앞 쪽으로 보냈는데 그 조회가 실패
    rerender({ page: 1, data: undefined, isError: true, error: new Error('500') })

    expect(setPage).not.toHaveBeenCalled()
    expect(result.current.error).toBeInstanceOf(Error)
  })
})
