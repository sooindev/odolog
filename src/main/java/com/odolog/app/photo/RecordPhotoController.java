package com.odolog.app.photo;

import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.ResourceNotFoundException;
import com.odolog.app.photo.domain.PhotoTarget;
import com.odolog.app.photo.dto.response.RecordPhotoResponse;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.context.request.WebRequest;

import java.util.List;

@RestController
@RequestMapping("/api/vehicles/{vehicleId}")
public class RecordPhotoController {

    private final RecordPhotoService recordPhotoService;

    public RecordPhotoController(RecordPhotoService recordPhotoService) {
        this.recordPhotoService = recordPhotoService;
    }

    /** 본문은 JPEG 바이트 그대로. multipart 를 쓰지 않아 파일 이름·형식을 따로 다루지 않음 */
    @PostMapping(path = "/{target:" + PhotoTarget.PATH_PATTERN + "}/{recordId}/photos",
            consumes = MediaType.IMAGE_JPEG_VALUE)
    public ResponseEntity<RecordPhotoResponse> attach(@PathVariable String vehicleId,
                                                      @PathVariable String target,
                                                      @PathVariable String recordId,
                                                      @RequestBody byte[] content,
                                                      @LoginUser Long requesterId) {
        // 경로 패턴이 이미 거른 값이라 비는 일 없음
        PhotoTarget photoTarget = PhotoTarget.fromPath(target)
                .orElseThrow(() -> new ResourceNotFoundException(ErrorCode.NOT_FOUND, "없는 경로입니다: " + target));
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(recordPhotoService.attach(requesterId, vehicleId, photoTarget, recordId, content));
    }

    @GetMapping("/photos")
    public ResponseEntity<List<RecordPhotoResponse>> findByVehicle(@PathVariable String vehicleId,
                                                                   @LoginUser Long requesterId) {
        return ResponseEntity.ok(recordPhotoService.findByVehicle(requesterId, vehicleId));
    }

    /**
     * 사진 내용. 한 번 올린 사진은 바뀌지 않아 공개 id 가 곧 ETag
     * no-cache 라 볼 때마다 소유를 다시 묻고, 같으면 304 로 본문을 아낌
     */
    @GetMapping("/photos/{photoId}")
    public ResponseEntity<byte[]> content(@PathVariable String vehicleId,
                                          @PathVariable String photoId,
                                          @LoginUser Long requesterId,
                                          WebRequest webRequest) {
        byte[] content = recordPhotoService.findContent(requesterId, vehicleId, photoId);
        String etag = "\"" + photoId + "\"";
        if (webRequest.checkNotModified(etag)) {
            return null;
        }
        return ResponseEntity.ok()
                .contentType(MediaType.IMAGE_JPEG)
                .cacheControl(CacheControl.noCache().cachePrivate())
                .eTag(etag)
                .header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.inline().build().toString())
                .body(content);
    }

    @DeleteMapping("/photos/{photoId}")
    public ResponseEntity<Void> delete(@PathVariable String vehicleId,
                                       @PathVariable String photoId,
                                       @LoginUser Long requesterId) {
        recordPhotoService.delete(requesterId, vehicleId, photoId);
        return ResponseEntity.noContent().build();
    }
}
