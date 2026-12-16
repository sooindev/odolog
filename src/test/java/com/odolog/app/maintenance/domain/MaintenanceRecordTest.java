package com.odolog.app.maintenance.domain;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

/** 만든 종류와 기록의 관계 */
class MaintenanceRecordTest {

    private final CustomServiceType dashcam = new CustomServiceType(null, "블랙박스 점검", null, 12);

    private MaintenanceRecord recordWith(String description) {
        return new MaintenanceRecord(null, ServiceType.ENGINE_OIL, dashcam, description, null, "KRW", null,
                LocalDate.of(2026, 3, 1));
    }

    @Test
    @DisplayName("만든 종류를 가리키는 기록은 종류가 늘 기타다")
    void customTypeForcesOther() {
        MaintenanceRecord record = recordWith(null);
        assertThat(record.getType()).isEqualTo(ServiceType.OTHER);

        record.changeType(ServiceType.TIRE, null);
        assertThat(record.getType()).isEqualTo(ServiceType.TIRE);
        assertThat(record.getCustomType()).isNull();

        record.changeType(ServiceType.TIRE, dashcam);
        assertThat(record.getType()).isEqualTo(ServiceType.OTHER);
    }

    @Test
    @DisplayName("종류를 지우면 기록은 기타로 남고 이름은 설명으로 옮겨진다")
    void detachMovesNameToDescription() {
        MaintenanceRecord empty = recordWith(null);
        empty.detachCustomType();
        assertThat(empty.getCustomType()).isNull();
        assertThat(empty.getDescription()).isEqualTo("블랙박스 점검");

        MaintenanceRecord described = recordWith("메모리 카드 교체");
        described.detachCustomType();
        assertThat(described.getDescription()).isEqualTo("블랙박스 점검 · 메모리 카드 교체");
    }

    @Test
    @DisplayName("설명 칸이 넘치면 이름을 붙이지 않고 설명을 지킨다")
    void detachKeepsLongDescription() {
        String longText = "가".repeat(250);
        MaintenanceRecord record = recordWith(longText);
        record.detachCustomType();
        assertThat(record.getDescription()).isEqualTo(longText);
    }
}
