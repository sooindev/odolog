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
 * 서버가 받는 통화마다 화면 money.ts·iOS Units.swift 의 소수 자리가 서버(JDK)와 같은지
 * 다르면 같은 저장값이 화면에서 100배로 읽힘(폐지 통화 ESP·ITL 이 그랬음)
 */
class CurrencyMinorUnitsSyncTest {

    private static final Path FRONTEND_MONEY = Path.of("frontend/src/shared/lib/money.ts");

    private static final Path IOS_UNITS = Path.of("ios/OdoLog/Shared/Format/Units.swift");

    @Test
    @DisplayName("서버가 받는 모든 통화의 소수 자리가 웹 화면 표와 같다")
    void webTableMatchesServer() throws Exception {
        Map<String, Integer> table = readTable(FRONTEND_MONEY,
                "MINOR_UNITS: Record<string, number> = \\{(.*?)}", "([A-Z]{3}): (\\d)");
        assertThat(mismatched(table)).as("money.ts 의 MINOR_UNITS 에 서버 값으로 더할 것").isEmpty();
    }

    @Test
    @DisplayName("서버가 받는 모든 통화의 소수 자리가 iOS 표와 같다")
    void iosTableMatchesServer() throws Exception {
        Map<String, Integer> table = readTable(IOS_UNITS,
                "minorUnits: \\[String: Int] = \\[(.*?)]", "\"([A-Z]{3})\": (\\d)");
        assertThat(mismatched(table)).as("Units.swift 의 minorUnits 에 서버 값으로 더할 것").isEmpty();
    }

    private static Map<String, Integer> readTable(Path file, String blockPattern, String entryPattern) throws Exception {
        Matcher block = Pattern.compile(blockPattern, Pattern.DOTALL).matcher(Files.readString(file));
        assertThat(block.find()).as(file + " 에서 소수 자리 표를 찾지 못함").isTrue();

        Map<String, Integer> table = new HashMap<>();
        Matcher entry = Pattern.compile(entryPattern).matcher(block.group(1));
        while (entry.find()) {
            table.put(entry.group(1), Integer.parseInt(entry.group(2)));
        }
        assertThat(table).as(file + " 의 표가 비어 있음").isNotEmpty();
        return table;
    }

    private static Map<String, Integer> mismatched(Map<String, Integer> table) {
        Map<String, Integer> mismatched = new HashMap<>();
        for (Currency currency : Currency.getAvailableCurrencies()) {
            String code = currency.getCurrencyCode();
            if (!CurrencyCode.isKnown(code)) {
                continue;
            }
            // 표에 없으면 화면은 2 로 읽음
            int shown = table.getOrDefault(code, 2);
            if (shown != currency.getDefaultFractionDigits()) {
                mismatched.put(code, currency.getDefaultFractionDigits());
            }
        }
        return mismatched;
    }
}
