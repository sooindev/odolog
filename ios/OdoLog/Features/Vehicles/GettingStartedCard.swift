import SwiftUI

/// 타던 차를 등록한 뒤의 첫 단계들(웹 GettingStartedCard). 실제 입력이 곧 안내
/// 완료 여부는 저장된 기록으로 판정(따로 저장하지 않음). 다 끝나면 사라짐
struct GettingStartedCard: View {
    enum Step: CaseIterable {
        case odometer, services, fuel, efficiency
    }

    let serviceCount: Int
    let fuel: FuelSummaryResponse
    let openQuickService: () -> Void
    let openFuel: () -> Void
    /// 전기차면 주유·연비 단계를 충전·전비 문구로
    var electric = false
    /// 닫은 안내. 기기별 편의라 서버에 두지 않음
    @Binding var hidden: Bool

    @Environment(\.formatter) private var f

    /// 닫은 안내를 기억하는 키. 웹과 같은 이름
    static func hiddenKey(_ vehicleId: String) -> String {
        "odolog-getting-started-hidden:" + vehicleId
    }

    /// 단계별 완료. 주행거리는 등록할 때 필수라 늘 완료(새 차 0km 도 적은 값)
    static func done(serviceCount: Int, fuel: FuelSummaryResponse) -> [Step: Bool] {
        [
            .odometer: true,
            .services: serviceCount > 0,
            .fuel: fuel.recordCount >= 1,
            // 서버가 구간을 하나라도 셌는지. 뺀 구간도 계산은 된 것, 기준점은 일부러 새로 시작한 것
            // 연비·전비 어느 쪽이든. 플러그인은 먼저 나온 쪽으로 완료
            .efficiency: fuel.averageEfficiency != nil
                || fuel.excludedSegmentCount + fuel.longSegmentCount > 0
                || fuel.resetPointId != nil
                || fuel.electric.map { $0.averageEfficiency != nil || $0.excludedSegmentCount + $0.longSegmentCount > 0 || $0.resetPointId != nil } == true,
        ]
    }

    /// 그릴지. 부모가 묶음 간격을 남기지 않게 먼저 묻는다
    static func isVisible(hidden: Bool, serviceCount: Int, fuel: FuelSummaryResponse) -> Bool {
        !hidden && done(serviceCount: serviceCount, fuel: fuel).values.contains(false)
    }

    var body: some View {
        let done = Self.done(serviceCount: serviceCount, fuel: fuel)
        let doneCount = Step.allCases.filter { done[$0] == true }.count
        // 지금 할 단계 하나만 설명을 펼침. 나머지는 제목만
        let current = Step.allCases.first { done[$0] != true }

        Card {
            CardHeader(title: "시작하기", description: "타던 차도 오늘부터 기록하면\u{00A0}됩니다.\n아래 순서대로 하면 다음 정비와 연비가 저절로\u{00A0}채워집니다.") {
                Button("안내 닫기") { hidden = true }
                    .buttonStyle(.ghost(.small))
            }

            Text("\(f.count(Step.allCases.count))단계 중 \(f.count(doneCount))단계 완료")
                .type(.caption)
                .monospacedDigit()
                .foregroundStyle(Odo.muted)

            VStack(spacing: 0) {
                ForEach(Array(Step.allCases.enumerated()), id: \.element) { index, step in
                    if index > 0 { Hairline() }
                    row(step, number: index + 1, isDone: done[step] == true, isCurrent: step == current)
                        .padding(.vertical, 14)
                }
            }
        }
    }

    private func row(_ step: Step, number: Int, isDone: Bool, isCurrent: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            // 끝난 단계는 체크, 남은 단계는 번호. 색이 아니라 모양으로 구분
            ZStack {
                Circle().strokeBorder(isDone ? Odo.border : Odo.strong.opacity(0.3), lineWidth: 1)
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .semibold))
                } else {
                    Text(verbatim: f.count(number))
                        .type(.unit)
                        .monospacedDigit()
                }
            }
            .foregroundStyle(isDone ? Odo.muted : Odo.strong)
            .frame(width: 24, height: 24)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text(title(step))
                    .type(.body)
                    .fontWeight(isDone ? .regular : .medium)
                    .foregroundStyle(isDone ? Odo.muted : Odo.strong)
                    .accessibilityValue(isDone ? Text("완료") : Text(verbatim: ""))

                if isCurrent {
                    Text(detail(step))
                        .type(.caption)
                        .foregroundStyle(Odo.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    action(step)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func action(_ step: Step) -> some View {
        switch step {
        case .services:
            Button("적기", action: openQuickService)
                .buttonStyle(.glass(.small))
        case .fuel:
            Button(electric ? "충전 기록하기" : "주유 기록하기", action: openFuel)
                .buttonStyle(.glass(.small))
        case .odometer, .efficiency:
            // 주행거리는 늘 끝난 단계, 연비는 기다리는 단계라 누를 것이 없음
            EmptyView()
        }
    }

    private func title(_ step: Step) -> String {
        switch step {
        case .odometer: return String(localized: "지금 주행거리 적기", bundle: .app)
        case .services: return String(localized: "기억나는 최근 정비 적기", bundle: .app)
        case .fuel:
            return electric
                ? String(localized: "다음 충전 때 기록하기", bundle: .app)
                : String(localized: "다음 주유 때 기록하기", bundle: .app)
        case .efficiency:
            return electric
                ? String(localized: "두 번째 완충에서 첫 전비", bundle: .app)
                : String(localized: "두 번째 주유에서 첫 연비", bundle: .app)
        }
    }

    private func detail(_ step: Step) -> String {
        switch step {
        case .odometer:
            return String(localized: "계기판 숫자\u{00A0}그대로.\n다음 정비와 연비 판정의 기준이\u{00A0}됩니다.", bundle: .app)
        case .services:
            return String(localized: "언제 했는지만 기억나도\u{00A0}충분합니다.\n비용과 그때 주행거리는 몰라도\u{00A0}됩니다.", bundle: .app)
        case .fuel:
            return electric
                ? String(localized: "충전할 때 계기판 숫자와 충전량(kWh)을\u{00A0}적으세요.\n첫 기록은 전비의 기준점이\u{00A0}됩니다.", bundle: .app)
                : String(localized: "주유할 때 계기판 숫자와 주유량을\u{00A0}적으세요.\n첫 기록은 연비의 기준점이\u{00A0}됩니다.", bundle: .app)
        case .efficiency:
            return electric
                ? String(localized: "두 번째 완충을 적는 순간 그 사이 구간의 전비가\u{00A0}나옵니다.\n그다음부터는 충전할 때마다\u{00A0}쌓입니다.", bundle: .app)
                : String(localized: "두 번째 주유를 적는 순간 그 사이 구간의 연비가\u{00A0}나옵니다.\n그다음부터는 주유할 때마다\u{00A0}쌓입니다.", bundle: .app)
        }
    }
}
