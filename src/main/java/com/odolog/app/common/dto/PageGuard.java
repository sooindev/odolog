package com.odolog.app.common.dto;

import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.InvalidRequestException;
import org.springframework.data.domain.Pageable;

/**
 * 목록의 쪽 번호 상한. 쪽 × 크기가 int 를 넘으면 Spring Data 가 오프셋을 못 만들어 500
 * 넘지 않는 범위 밖 쪽은 그대로 빈 쪽(화면이 마지막 쪽으로 되돌림)
 */
public final class PageGuard {

    private PageGuard() {
    }

    public static Pageable rejectOverflow(Pageable pageable) {
        if ((long) pageable.getPageNumber() * pageable.getPageSize() > Integer.MAX_VALUE) {
            throw new InvalidRequestException(ErrorCode.VALIDATION_FAILED,
                    "page: 범위를 벗어난 페이지입니다 (" + pageable.getPageNumber() + ")", "page");
        }
        return pageable;
    }
}
