import { api } from '@/shared/api/client'
import type { PhotoTarget, RecordPhoto } from '@/features/photos/api/types'

/** 한 차량의 사진 목록. 기록 세 종류를 한 번에 */
export function fetchPhotos(vehicleId: string) {
  return api.get<RecordPhoto[]>(`/api/vehicles/${vehicleId}/photos`)
}

/** 사진 내용(JPEG). 세션 쿠키가 필요해 img src 대신 받아서 Blob 으로 */
export function fetchPhotoContent(vehicleId: string, photoId: string) {
  return api.getBlob(`/api/vehicles/${vehicleId}/photos/${photoId}`)
}

export function uploadPhoto(vehicleId: string, target: PhotoTarget, recordId: string, jpeg: Blob) {
  return api.upload<RecordPhoto>(`/api/vehicles/${vehicleId}/${target}/${recordId}/photos`, jpeg)
}

export function deletePhoto(vehicleId: string, photoId: string) {
  return api.del(`/api/vehicles/${vehicleId}/photos/${photoId}`)
}
