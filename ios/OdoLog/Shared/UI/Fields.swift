import SwiftUI

/// 단위가 붙는 숫자 입력칸. 오른쪽 정렬, 단위는 흐리게
struct NumberField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    var unit: String = ""
    var decimal = false
    var prompt: String = ""

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 6) {
                TextField(title, text: $text, prompt: Text(prompt))
                    .multilineTextAlignment(.trailing)
                    .keyboardType(decimal ? .decimalPad : .numberPad)
                    .labelsHidden()
                if !unit.isEmpty {
                    Text(unit)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// 기록 날짜. 1900-01-01 ~ 사용자의 오늘. 처음 받은 날짜가 더 늦으면 그날까지
struct RecordDateField: View {
    let title: LocalizedStringKey
    @Binding var date: Date
    let initial: Date?

    @Environment(\.formatter) private var f

    var body: some View {
        DatePicker(title, selection: $date, in: range, displayedComponents: .date)
            .environment(\.timeZone, f.timeZone)
            .environment(\.locale, f.locale)
    }

    private var range: ClosedRange<Date> {
        let lower = DateOnly.date(from: Limits.minRecordDate, timeZone: f.timeZone) ?? .distantPast
        let today = DateOnly.date(from: f.todayString, timeZone: f.timeZone) ?? Date()
        let upper = max(today, initial ?? today)
        // 그날 끝까지 고를 수 있게
        return lower...upper.addingTimeInterval(86_399)
    }
}

/// 입력칸 아래의 오류 한 줄
struct FormError: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
        }
    }
}

/// 지남·곧 표시
struct StatusBadge: View {
    let overdue: Bool
    let dueSoon: Bool

    var body: some View {
        if overdue {
            badge("지남", color: .red)
        } else if dueSoon {
            badge("곧", color: .orange)
        }
    }

    private func badge(_ text: LocalizedStringKey, color: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

/// 큰 숫자 하나와 이름표
struct Metric: View {
    let title: LocalizedStringKey
    let value: String
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let footnote {
                Text(footnote)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 입력칸 검사 실패. 화면에 그대로 보일 문구
struct InputProblem: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

extension String {
    /// 앞뒤 공백 제거. 서버 InputText 가 한 번 더 정리
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 비었으면 nil. 선택 입력의 "없음"
    var nilIfBlank: String? { trimmed.isEmpty ? nil : trimmed }
}
