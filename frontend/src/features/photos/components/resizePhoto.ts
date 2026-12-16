import { MAX_PHOTO_BYTES } from '@/shared/lib/limits'

/** 긴 변 상한(px). 영수증 글자가 읽히는 정도 */
const MAX_SIDE = 2000

/** 브라우저가 열지 못한 파일(HEIC 를 못 읽는 브라우저 등) */
export class UnreadablePhotoError extends Error {}

/**
 * 사진을 JPEG 로 다시 그림. 서버는 JPEG 2MB 까지만 받음
 * 다시 그리면 위치 정보(EXIF)도 빠짐. 방향은 createImageBitmap 이 미리 바로잡음
 */
export async function resizePhoto(file: Blob): Promise<Blob> {
  let bitmap: ImageBitmap
  try {
    bitmap = await createImageBitmap(file)
  } catch {
    throw new UnreadablePhotoError()
  }

  try {
    const fit = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height))
    // 화질을 먼저 낮추고, 그래도 크면 크기를 줄임
    for (const scale of [1, 0.7, 0.5]) {
      for (const quality of [0.85, 0.7, 0.55]) {
        const blob = await draw(bitmap, fit * scale, quality)
        if (blob.size <= MAX_PHOTO_BYTES) {
          return blob
        }
      }
    }
  } finally {
    bitmap.close()
  }
  throw new UnreadablePhotoError()
}

function draw(bitmap: ImageBitmap, scale: number, quality: number) {
  const canvas = document.createElement('canvas')
  canvas.width = Math.max(1, Math.round(bitmap.width * scale))
  canvas.height = Math.max(1, Math.round(bitmap.height * scale))
  const context = canvas.getContext('2d')
  if (context === null) {
    throw new UnreadablePhotoError()
  }
  // 투명한 PNG 가 검게 나오지 않게 흰 바탕
  context.fillStyle = '#ffffff'
  context.fillRect(0, 0, canvas.width, canvas.height)
  context.drawImage(bitmap, 0, 0, canvas.width, canvas.height)

  return new Promise<Blob>((resolve, reject) => {
    canvas.toBlob(
      (blob) => (blob === null ? reject(new UnreadablePhotoError()) : resolve(blob)),
      'image/jpeg',
      quality,
    )
  })
}
