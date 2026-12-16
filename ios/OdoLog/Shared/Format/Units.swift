import Foundation

/// 단위 체계. 백엔드 UnitSystem 대응. 모르는 값은 km/L
enum UnitSystem: String, CaseIterable, Identifiable {
    case kmPerL = "KM_PER_L"
    case lPer100km = "L_PER_100KM"
    case mpgUS = "MPG_US"
    case mpgUK = "MPG_UK"

    var id: String { rawValue }

    init(server value: String) {
        self = UnitSystem(rawValue: value) ?? .kmPerL
    }

    var label: String {
        switch self {
        case .kmPerL: return String(localized: "km/L (킬로미터·리터)", bundle: .app)
        case .lPer100km: return String(localized: "L/100km (킬로미터·리터)", bundle: .app)
        case .mpgUS: return String(localized: "mpg 미국 (마일·미국 갤런)", bundle: .app)
        case .mpgUK: return String(localized: "mpg 영국 (마일·리터)", bundle: .app)
        }
    }

    var usesMiles: Bool { self == .mpgUS || self == .mpgUK }

    /// 영국은 주유를 리터로, 연비만 영국 갤런
    var usesGallons: Bool { self == .mpgUS }

    var distanceUnit: String { usesMiles ? "mi" : "km" }
    var volumeUnit: String { usesGallons ? "gal" : "L" }

    var efficiencyUnit: String {
        switch self {
        case .kmPerL: return "km/L"
        case .lPer100km: return "L/100km"
        case .mpgUS, .mpgUK: return "mpg"
        }
    }

    /// 전비 표기. 연비와 같은 체계(kWh 는 나라마다 같아 부피 변환 없음)
    var electricEfficiencyUnit: String {
        switch self {
        case .kmPerL: return "km/kWh"
        case .lPer100km: return "kWh/100km"
        case .mpgUS, .mpgUK: return "mi/kWh"
        }
    }

    var lowerIsBetter: Bool { self == .lPer100km }
}

/// 거리·부피·연비 변환. 저장은 언제나 km·L, 변환은 화면에서만(웹 shared/lib/units.ts)
enum Units {
    static let kmPerMile = 1.609344
    static let litersPerUSGallon = 3.785411784
    static let litersPerUKGallon = 4.54609

    /// km → 화면 단위. 반올림 안 함
    static func fromKm(_ km: Double, _ system: UnitSystem) -> Double {
        system.usesMiles ? km / kmPerMile : km
    }

    /// 화면 단위 → km 정수. 너무 큰 값은 Int.max 로(상한 검사가 "너무 큽니다"로 거름)
    static func toKm(_ value: Double, _ system: UnitSystem) -> Int {
        clampedInt(system.usesMiles ? value * kmPerMile : value)
    }

    /// Double → Int. 범위 밖·무한을 그대로 바꾸면 앱이 멈춤(20자리 입력·붙여 넣은 inf)
    static func clampedInt(_ value: Double) -> Int {
        let rounded = value.rounded()
        guard rounded.isFinite, rounded < 1e15 else { return rounded < 0 ? Int.min : Int.max }
        return rounded > -1e15 ? Int(rounded) : Int.min
    }

    static func fromLiters(_ liters: Double, _ system: UnitSystem) -> Double {
        system.usesGallons ? liters / litersPerUSGallon : liters
    }

    /// 화면 단위 → L, 소수 2자리(서버 BigDecimal(6,2))
    static func toLiters(_ value: Double, _ system: UnitSystem) -> Double {
        let liters = system.usesGallons ? value * litersPerUSGallon : value
        return (liters * 100).rounded() / 100
    }

    /// km/L → 화면 표기. L/100km 는 뒤집힘
    static func fromKmPerLiter(_ kmPerLiter: Double, _ system: UnitSystem) -> Double {
        switch system {
        case .lPer100km: return kmPerLiter > 0 ? 100 / kmPerLiter : .nan
        case .mpgUS: return kmPerLiter * litersPerUSGallon / kmPerMile
        case .mpgUK: return kmPerLiter * litersPerUKGallon / kmPerMile
        case .kmPerL: return kmPerLiter
        }
    }

    /// km/kWh → 화면 표기. kWh/100km 는 뒤집힘
    static func fromKmPerKwh(_ kmPerKwh: Double, _ system: UnitSystem) -> Double {
        switch system {
        case .lPer100km: return kmPerKwh > 0 ? 100 / kmPerKwh : .nan
        case .mpgUS, .mpgUK: return kmPerKwh / kmPerMile
        case .kmPerL: return kmPerKwh
        }
    }
}

/// 금액은 통화의 최소 단위 정수(웹 shared/lib/money.ts). 기기 ICU 에 묻지 않음
enum Money {
    private static let minorUnits: [String: Int] = [
        "BIF": 0, "CLP": 0, "DJF": 0, "GNF": 0, "ISK": 0, "JPY": 0, "KMF": 0, "KRW": 0, "PYG": 0, "RWF": 0,
        "UGX": 0, "UYI": 0, "VND": 0, "VUV": 0, "XAF": 0, "XOF": 0, "XPF": 0,
        "BHD": 3, "IQD": 3, "JOD": 3, "KWD": 3, "LYD": 3, "OMR": 3, "TND": 3,
        "CLF": 4, "UYW": 4,
        "ADP": 0, "BEF": 0, "BYB": 0, "BYR": 0, "ESP": 0, "GRD": 0, "ITL": 0, "LUF": 0, "MGF": 0, "PTE": 0,
        "ROL": 0, "TPE": 0, "TRL": 0,
    ]

    /// 화폐가 아닌 코드. 서버가 거절
    private static let notMoney: Set<String> = [
        "XAG", "XAU", "XBA", "XBB", "XBC", "XBD", "XDR", "XFO", "XFU", "XPD", "XPT", "XSU", "XTS", "XUA", "XXX",
    ]

    static func isMoney(_ currency: String) -> Bool { !notMoney.contains(currency) }

    static func fractionDigits(_ currency: String) -> Int { minorUnits[currency] ?? 2 }

    static func toMinor(_ major: Double, _ currency: String) -> Int {
        Units.clampedInt(major * pow(10, Double(fractionDigits(currency))))
    }

    static func fromMinor(_ minor: Int, _ currency: String) -> Double {
        Double(minor) / pow(10, Double(fractionDigits(currency)))
    }

    /// 고를 수 있는 통화 목록
    static var selectableCurrencies: [String] {
        Locale.commonISOCurrencyCodes.filter(isMoney).sorted()
    }
}

/// 입력 상한. 백엔드 InputLimits 와 같은 숫자(의도한 중복)
enum Limits {
    static let maxOdometer = 2_000_000
    static let maxAmount = 2_000_000_000
    static let maxLiters = 9999.99
    static let maxKwh = 9999.99
    static let maxPasswordBytes = 72
    static let maxEmailLength = 100
    static let maxNicknameLength = 30
    static let maxPlateLength = 20
    static let maxManufacturerLength = 50
    static let maxModelNameLength = 100
    static let maxMemoLength = 255
    /// 영수증 사진. 백엔드 InputLimits.MAX_PHOTO_BYTES·MAX_PHOTOS_PER_RECORD
    static let maxPhotoBytes = 2 * 1024 * 1024
    static let maxPhotosPerRecord = 3
    static let maxIntervalKm = 500_000
    static let maxIntervalMonths = 120
    static let minRecordDate = "1900-01-01"
    static let maxRenewalNameLength = 50
    static let maxServiceTypeNameLength = 50
    /// 마감일 상한. 오늘에서 이만큼 뒤 해의 전년 말까지(서버 상한 안쪽)
    static let maxDueYearsAhead = 30
}

/// 주행거리 입력 판정. 웹 shared/lib/odometer.ts 의 사본
enum OdometerCheck {
    /// 자릿수 오타로 보이는 급증. 3배 이상이면서 1만km 이상, 기존 0 은 제외(첫 입력)
    static func looksBigJump(_ value: Int, base: Int) -> Bool {
        guard base > 0 else { return false }
        return value >= base * 3 && value - base >= 10_000
    }
}
