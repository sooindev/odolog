import Foundation
import ObjectiveC

/// 화면 언어. 기기 언어가 아니라 계정 설정을 따름(웹 I18nProvider 와 같은 순서)
/// 계정 언어 > 로그인 전에 고른 언어 > 기기 언어
nonisolated enum AppLocalization {
    /// 로그인 전에 고른 언어. 로그인하면 계정 언어로 덮음(로그아웃해도 언어가 안 바뀌게)
    static let storageKey = "odolog-language"

    /// 문구를 찾을 묶음. 메인 번들의 조회를 이 언어의 lproj 로 돌림
    nonisolated(unsafe) private static var current: Bundle?
    nonisolated(unsafe) private static var currentCode: String?

    static func apply(_ language: AppLanguage) {
        guard currentCode != language.lproj else { return }
        currentCode = language.lproj
        // 원문(한국어)은 lproj 가 없음. nil 이면 키(원문) 그대로
        current = Bundle.main.path(forResource: language.lproj, ofType: "lproj").flatMap(Bundle.init(path:))
        if object_getClass(Bundle.main) != LanguageBundle.self {
            object_setClass(Bundle.main, LanguageBundle.self)
        }
    }

    fileprivate static var bundle: Bundle? { current }

    /// 지금 언어의 문구 묶음. String(localized:) 는 Bundle.main 바꿔 끼우기를 거치지 않아 직접 넘김
    static var languageBundle: Bundle { current ?? .main }
    fileprivate static var isActive: Bool { currentCode != nil }
}

/// Bundle.main 의 문구 조회만 바꿔 끼움. 앱을 다시 켜지 않고 언어가 바뀌게
nonisolated private final class LanguageBundle: Bundle, @unchecked Sendable {
    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        guard AppLocalization.isActive else {
            return super.localizedString(forKey: key, value: value, table: tableName)
        }
        if let bundle = AppLocalization.bundle {
            return bundle.localizedString(forKey: key, value: value, table: tableName)
        }
        // 기기 언어의 번역으로 새지 않게 원문으로
        return (value?.isEmpty == false ? value : nil) ?? key
    }
}

extension Bundle {
    /// 화면 언어의 문구 묶음. String(localized: …, bundle: .app)
    nonisolated static var app: Bundle { AppLocalization.languageBundle }
}

nonisolated extension AppLanguage {
    /// 문구 파일 폴더 이름
    var lproj: String {
        switch self {
        case .ko: return "ko"
        case .en: return "en"
        case .ja: return "ja"
        case .zh: return "zh-Hans"
        }
    }

    /// 로그인 전 화면의 언어. 고른 적이 없으면 기기 언어
    static var chosen: AppLanguage {
        UserDefaults.standard.string(forKey: AppLocalization.storageKey).flatMap(AppLanguage.init(rawValue:)) ?? .device
    }
}
