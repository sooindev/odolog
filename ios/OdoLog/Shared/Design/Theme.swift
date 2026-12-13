import SwiftUI

/// 화면 모드. system 은 세 번째 색이 아니라 "정하지 않음"(DESIGN 14)
enum ThemeChoice: String, CaseIterable, Identifiable {
    case system, light, dark

    static let storageKey = "odolog-theme"

    var id: String { rawValue }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .system: return "시스템 설정 따름"
        case .light: return "라이트 모드"
        case .dark: return "다크 모드"
        }
    }
}

/// 로그인 전 화면의 조작 둘. 화면 모드는 지금의 반대로 바로, 언어는 메뉴(웹 헤더와 같은 자리)
struct PreLoginControls: View {
    @AppStorage(ThemeChoice.storageKey) private var theme = ThemeChoice.system.rawValue
    @AppStorage(AppLocalization.storageKey) private var language = ""
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 8) {
            // 아이콘은 바뀔 모드(라이트에서는 달)
            Button {
                theme = (colorScheme == .dark ? ThemeChoice.light : .dark).rawValue
            } label: {
                Image(systemName: colorScheme == .dark ? "sun.max" : "moon")
                    .frame(width: 20, height: 20)
            }
            .accessibilityLabel(colorScheme == .dark ? Text("라이트 모드로 바꾸기") : Text("다크 모드로 바꾸기"))
            .buttonStyle(.glass(.small))

            Menu {
                Picker(selection: Binding(
                    get: { AppLanguage(rawValue: language) ?? .device },
                    set: { language = $0.rawValue }
                )) {
                    // 언어 이름은 각자 자기 글자
                    ForEach(AppLanguage.allCases) { option in
                        Text(verbatim: option.nativeName).tag(option)
                    }
                } label: {
                    Text("언어 · Language")
                }
            } label: {
                Image(systemName: "globe")
                    .frame(width: 20, height: 20)
                    .accessibilityLabel(Text("언어 · Language"))
            }
            .buttonStyle(.glass(.small))
        }
    }
}
