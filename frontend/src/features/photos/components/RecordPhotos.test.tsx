import { cleanup, fireEvent, screen } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { RecordPhotos } from '@/features/photos/components/RecordPhotos'
import { answerDialog, renderWithProviders } from '@/shared/lib/renderWithProviders'

vi.mock('@/features/photos/api/endpoints', () => ({
  fetchPhotos: vi.fn(),
  fetchPhotoContent: vi.fn(),
  uploadPhoto: vi.fn(),
  deletePhoto: vi.fn(),
}))

// jsdom 에는 캔버스·createImageBitmap 이 없어 다시 그리기는 따로 흉내
vi.mock('@/features/photos/components/resizePhoto', () => ({
  UnreadablePhotoError: class extends Error {},
  resizePhoto: vi.fn(),
}))

const { fetchPhotos, fetchPhotoContent, uploadPhoto, deletePhoto } = await import('@/features/photos/api/endpoints')
const { resizePhoto, UnreadablePhotoError } = await import('@/features/photos/components/resizePhoto')

const JPEG = new Blob([new Uint8Array([0xff, 0xd8, 0xff])], { type: 'image/jpeg' })

function render() {
  return renderWithProviders(<RecordPhotos vehicleId="vehicle00001" target="expenses" recordId="record000001" />)
}

function choose(...names: string[]) {
  const input = document.querySelector('input[type="file"]') as HTMLInputElement
  const files = names.map((name) => new File(['x'], name, { type: 'image/png' }))
  fireEvent.change(input, { target: { files } })
}

describe('RecordPhotos', () => {
  afterEach(cleanup)

  beforeEach(() => {
    vi.mocked(fetchPhotos).mockReset().mockResolvedValue([
      { id: 'photo0000001', recordId: 'record000001' },
      { id: 'photo0000002', recordId: 'otherRecord1' },
    ])
    vi.mocked(fetchPhotoContent).mockReset().mockResolvedValue(JPEG)
    vi.mocked(uploadPhoto).mockReset().mockResolvedValue({ id: 'photo0000003', recordId: 'record000001' })
    vi.mocked(deletePhoto).mockReset().mockResolvedValue(undefined)
    vi.mocked(resizePhoto).mockReset().mockResolvedValue(JPEG)
  })

  it('이 기록의 사진만 보인다', async () => {
    render()

    expect(await screen.findByRole('button', { name: '사진 1 크게 보기' })).toBeTruthy()
    expect(screen.queryByRole('button', { name: '사진 2 크게 보기' })).toBeNull()
    expect(screen.getByRole('button', { name: /사진 붙이기/ })).toBeTruthy()
  })

  it('고른 사진을 다시 그려 이 기록에 올린다. 남은 자리보다 많으면 넘친 만큼 알린다', async () => {
    render()
    await screen.findByRole('button', { name: '사진 1 크게 보기' })

    choose('a.png', 'b.png', 'c.png')

    await vi.waitFor(() => expect(uploadPhoto).toHaveBeenCalledTimes(2))
    expect(uploadPhoto).toHaveBeenCalledWith('vehicle00001', 'expenses', 'record000001', JPEG)
    expect(await screen.findByText('기록 하나에 사진은 3장까지입니다.')).toBeTruthy()
  })

  it('세 장이면 붙이기 버튼이 없다', async () => {
    vi.mocked(fetchPhotos).mockResolvedValue(
      ['1', '2', '3'].map((n) => ({ id: `photo000000${n}`, recordId: 'record000001' })),
    )
    render()

    await screen.findByRole('button', { name: '사진 3 크게 보기' })
    expect(screen.queryByRole('button', { name: /사진 붙이기/ })).toBeNull()
  })

  it('브라우저가 못 읽는 파일이면 형식을 안내하고 올리지 않는다', async () => {
    vi.mocked(resizePhoto).mockRejectedValue(new UnreadablePhotoError())
    render()
    await screen.findByRole('button', { name: '사진 1 크게 보기' })

    choose('a.heic')

    expect(await screen.findByText(/이 사진을 읽지 못했습니다/)).toBeTruthy()
    expect(uploadPhoto).not.toHaveBeenCalled()
  })

  it('지우기는 한 번 묻고 지운다', async () => {
    render()
    fireEvent.click(await screen.findByRole('button', { name: '사진 지우기 1' }))
    await answerDialog('삭제')

    await vi.waitFor(() => expect(deletePhoto).toHaveBeenCalledWith('vehicle00001', 'photo0000001'))
  })
})
