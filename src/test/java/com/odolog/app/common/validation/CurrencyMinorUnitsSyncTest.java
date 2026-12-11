package com.odolog.app.common.validation;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Currency;
import java.util.HashMap;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * 서버가 받는 통화마다 화면 money.ts 의 소수 자리가 서버(JDK)와 같은지
 * 다르면 같은 저장값이 화면에서 100배로 읽힘(폐지 통화 ESP·ITL 이 그랬음)
 */
class CurrencyMinorUnitsSyncTest {

    private static final Path FRONTEND_MONEY = Path.of("frontend/src/shared/lib/money.ts");

    @Test
    @DisplayName("서버가 받는 모든 통화의 소수 자리가 화면 표와 같다")
    void everyAcceptedCurrencyHasSameMinorUnits() throws Exception {
        String source = Files.readString(FRONTEND_MONEY);
        Matcher block = Pattern.compile("MINOR_UNITS: Record<string, number> = \\{(.*?)}", Pattern.DOTALL).matcher(source);
        assertThat(block.find()).as("money.ts 에서 MINOR_UNITS 를 찾지 못함").isTrue();

        Map<String, Integer> frontend = new HashMap<>();
        Matcher entry = Pattern.compile("([A-Z]{3}): (\\d)").matcher(block.group(1));
        while (entry.find()) {
            frontend.put(entry.group(1), Integer.parseInt(entry.group(2)));
        }

        Map<String, Integer> mismatched = new HashMap<>();
        for (Currency currency : Currency.getAvailableCurrencies()) {
            String code = currency.getCurrencyCode();
            if (!CurrencyCode.isKnown(code)) {
                continue;
            }
            // 표에 없으면 화면은 2 로 읽음
            int shown = frontend.getOrDefault(code, 2);
            if (shown != currency.getDefaultFractionDigits()) {
                mismatched.put(code, currency.getDefaultFractionDigits());
            }
        }

        assertThat(mismatched).as("money.ts 의 MINOR_UNITS 에 서버 값으로 더할 것").isEmpty();
    }
}
