import AppIntents

/// Siri·단축어·Spotlight 에 앱을 설치하자마자 보이는 동작. 문구는 AppShortcuts.xcstrings(네 언어)
struct OdoLogShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NewRecordIntent(kind: .fuel),
            phrases: [
                "\(.applicationName)에 주유 기록",
                "\(.applicationName) 주유 기록하기",
            ],
            shortTitle: "주유 기록하기",
            systemImageName: "fuelpump"
        )
        AppShortcut(
            intent: NewRecordIntent(kind: .maintenance),
            phrases: [
                "\(.applicationName)에 정비 기록",
                "\(.applicationName) 정비 기록하기",
            ],
            shortTitle: "정비 기록하기",
            systemImageName: "wrench.and.screwdriver"
        )
        AppShortcut(
            intent: NewRecordIntent(kind: .expense),
            phrases: [
                "\(.applicationName)에 지출 기록",
                "\(.applicationName) 지출 기록하기",
            ],
            shortTitle: "지출 기록하기",
            systemImageName: "receipt"
        )
    }
}
