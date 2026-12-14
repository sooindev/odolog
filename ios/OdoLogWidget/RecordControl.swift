import AppIntents
import SwiftUI
import WidgetKit

/// 제어 센터·잠금 화면·동작 버튼의 "새 기록 적기". 누르면 앱이 그 차의 폼으로 열림
struct RecordControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(kind: "app.odolog.ios.new-record", intent: RecordControlConfiguration.self) { configuration in
            ControlWidgetButton(action: NewRecordIntent(kind: configuration.kind, vehicle: configuration.vehicle)) {
                Label {
                    Text(configuration.kind.actionTitle)
                    if let vehicle = configuration.vehicle {
                        Text(verbatim: vehicle.name)
                    }
                } icon: {
                    Image(systemName: configuration.kind.symbol)
                }
            }
        }
        .displayName("새 기록 적기")
        .description("차를 골라 두면 누를 때 그 차의 기록 폼이 바로 열립니다.")
        .promptsForUserConfiguration()
    }
}
