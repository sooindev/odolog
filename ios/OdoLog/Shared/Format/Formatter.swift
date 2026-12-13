import Foundation

/// 언어. 백엔드 Language 대응
enum AppLanguage: String, CaseIterable, Identifiable {
    case ko = "KO", en = "EN", ja = "JA", zh = "ZH"

    var id: String { rawValue }

    /// 자기 글자로 적은 이름
    var nativeName: String {
        switch self {
        case .ko: return "한국어"
        case .en: return "English"
        case .ja: return "日本語"
        case .zh: return "简体中文"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .ko: return "ko_KR"
        case .en: return "en_US"
        case .ja: return "ja_JP"
        case .zh: return "zh_CN"
        }
    }

    /// 기기 언어 → 앱 언어. 목록 밖은 영어
    static var device: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return [ "ko": .ko, "en": .en, "ja": .ja, "zh": .zh ][code] ?? .en
    }
}

/// 숫자·금액·날짜·거리·연비 표기(웹의 f). 사용자 설정을 따름
struct Formatter {
    let locale: Locale
    let units: UnitSystem
    let currency: String
    let timeZone: TimeZone

    init(user: UserResponse) {
        locale = Locale(identifier: (AppLanguage(rawValue: user.language) ?? .ko).localeIdentifier)
        units = UnitSystem(server: user.unitSystem)
        currency = user.currency
        timeZone = TimeZone(identifier: user.timeZone) ?? .current
    }

    func number(_ value: Double, digits: Int = 0) -> String {
        value.formatted(.number.locale(locale).precision(.fractionLength(digits)))
    }

    func count(_ value: Int) -> String {
        value.formatted(.number.locale(locale))
    }

    /// km 저장값 → "12,345 km" / "7,671 mi"
    func distance(_ km: Int) -> String {
        "\(number(Units.fromKm(Double(km), units))) \(units.distanceUnit)"
    }

    func liters(_ liters: Double) -> String {
        "\(number(Units.fromLiters(liters, units), digits: 2)) \(units.volumeUnit)"
    }

    func efficiency(_ kmPerLiter: Double) -> String {
        let value = Units.fromKmPerLiter(kmPerLiter, units)
        guard value.isFinite else { return "—" }
        return "\(number(value, digits: 1)) \(units.efficiencyUnit)"
    }

    /// 최소 단위 금액 → 그 통화 표기
    func money(_ minor: Int, currency code: String? = nil) -> String {
        let code = code ?? currency
        let digits = Money.fractionDigits(code)
        return Money.fromMinor(minor, code)
            .formatted(.currency(code: code).locale(locale).precision(.fractionLength(digits)))
    }

    /// "2026-12-14" → 지역 표기
    func date(_ value: String) -> String {
        guard let date = DateOnly.date(from: value, timeZone: timeZone) else { return value }
        var style = Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    func month(_ value: String) -> String {
        guard let date = DateOnly.date(from: value + "-01", timeZone: timeZone) else { return value }
        var style = Date.FormatStyle().month(.abbreviated).locale(locale)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// 사용자 시간대의 오늘(UserToday 와 같은 기준)
    var today: Date { Date() }

    var todayString: String { DateOnly.string(from: Date(), timeZone: timeZone) }
}

/// "YYYY-MM-DD" 와 Date 사이. 사용자 시간대의 그날 0시로
enum DateOnly {
    static func calendar(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    static func date(from value: String, timeZone: TimeZone) -> Date? {
        let parts = value.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar(timeZone).date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    static func string(from date: Date, timeZone: TimeZone) -> String {
        let c = calendar(timeZone).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

/// 입력칸 문자열 → 숫자. 쉼표 소수점·천 단위 공백 허용
enum NumberInput {
    static func parse(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " ", with: "")
        guard !cleaned.isEmpty else { return nil }
        // 쉼표 하나에 점이 없으면 소수점, 그 밖의 쉼표는 천 단위
        let normalized = (cleaned.filter { $0 == "," }.count == 1 && !cleaned.contains("."))
            ? cleaned.replacingOccurrences(of: ",", with: ".")
            : cleaned.replacingOccurrences(of: ",", with: "")
        return Double(normalized)
    }

    /// 입력칸 초기값. 쉼표 없이, 불필요한 0 없이
    static func text(_ value: Double, digits: Int) -> String {
        let formatted = String(format: "%.\(digits)f", value)
        guard digits > 0 else { return formatted }
        var trimmed = formatted
        while trimmed.hasSuffix("0") { trimmed.removeLast() }
        if trimmed.hasSuffix(".") { trimmed.removeLast() }
        return trimmed
    }
}
