package com.odolog.app.common.dto;

import com.odolog.app.common.exception.type.InvalidRequestException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.PageRequest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class PageGuardTest {

    @Test
    @DisplayName("쪽 × 크기가 int 를 넘으면 400 — 그대로 두면 Spring Data 가 오프셋을 못 만들어 500")
    void rejectsOffsetOverflow() {
        assertThatThrownBy(() -> PageGuard.rejectOverflow(PageRequest.of(Integer.MAX_VALUE, 10)))
                .isInstanceOf(InvalidRequestException.class);
    }

    @Test
    @DisplayName("범위 밖이어도 넘치지 않는 쪽은 그대로 통과한다 — 빈 쪽은 화면이 마지막 쪽으로 되돌림")
    void passesLargeButSafePage() {
        PageRequest pageable = PageRequest.of(1_000_000, 10);

        assertThat(PageGuard.rejectOverflow(pageable)).isSameAs(pageable);
    }
}
