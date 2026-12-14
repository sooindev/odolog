import SwiftUI

/// 주유 기록 등록·수정. 주유량·금액은 모르면 비움
struct FuelFormView: View {
    let vehicle: VehicleResponse
    let record: FuelRecordResponse?
    let onSaved: () -> Void

    @Environment(\.formatter) private var f
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var odometer = ""
    @State private var liters = ""
    @State private var cost = ""
    @State private var fullTank = true
    @State private var memo = ""
    @State private var initial = (odometer: "", liters: "", cost: "")
    @State private var filled = false
    @State private var saving = false
    @State private var errorMessage: String?
    @State private var pendingJump: OdometerJump?

    private var currency: String {
        if let record, record.totalCost != nil { return record.currency }
        return f.currency
    }

    var body: some View {
        NavigationStack {
            OdoForm {
                Section {
                    RecordDateField(title: "주유한 날", date: $date, initial: record.flatMap { DateOnly.date(from: $0.fueledAt, timeZone: f.timeZone) })
                    NumberField(title: "주행거리", text: $odometer, unit: f.units.distanceUnit)
                }

                Section {
                    NumberField(title: "주유량", text: $liters, unit: f.units.volumeUnit, decimal: true, prompt: String(localized: "모름", bundle: .app))
                    NumberField(title: "결제 금액", text: $cost, unit: currency, decimal: Money.fractionDigits(currency) > 0, prompt: String(localized: "모름", bundle: .app))
                    Toggle("가득 채움", isOn: $fullTank)
                } footer: {
                    Text("연비는 가득 채운 주유에서 다음 가득 채운 주유까지로\u{00A0}계산합니다.\n덜 채운 양은 다음 가득 주유 구간에\u{00A0}합칩니다.")
                }

                Section("메모") {
                    TextField("예: 셀프 주유소", text: $memo, axis: .vertical)
                }

                if let errorMessage {
                    Section { FormError(message: errorMessage) }
                }
            }
            .navigationTitle(record == nil ? "주유 기록" : "주유 기록 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }.disabled(saving)
                }
            }
            .odometerJumpConfirm($pendingJump) { save(jumpConfirmed: true) }
            .onAppear(perform: fill)
        }
    }

    private func fill() {
        guard !filled else { return }
        filled = true
        if let record {
            date = DateOnly.date(from: record.fueledAt, timeZone: f.timeZone) ?? Date()
            odometer = NumberInput.text(Units.fromKm(Double(record.odometer), f.units), digits: 0)
            liters = record.liters.map { NumberInput.text(Units.fromLiters($0, f.units), digits: 2) } ?? ""
            cost = record.totalCost.map { NumberInput.text(Money.fromMinor($0, record.currency), digits: Money.fractionDigits(record.currency)) } ?? ""
            fullTank = record.fullTank
            memo = record.memo ?? ""
        } else {
            odometer = NumberInput.text(Units.fromKm(Double(vehicle.odometer), f.units), digits: 0)
        }
        initial = (odometer, liters, cost)
    }

    private func save(jumpConfirmed: Bool = false) {
        errorMessage = nil

        // 손대지 않은 칸은 저장값 그대로(단위 왕복 오차 방지)
        let km: Int
        if odometer == initial.odometer {
            km = record?.odometer ?? vehicle.odometer
        } else {
            guard let value = NumberInput.parse(odometer), value >= 0 else {
                errorMessage = String(localized: "주행거리를 숫자로 적어\u{00A0}주세요.", bundle: .app)
                return
            }
            km = Units.toKm(value, f.units)
        }
        guard km <= Limits.maxOdometer else {
            errorMessage = String(localized: "주행거리가 너무 큽니다.", bundle: .app)
            return
        }

        var litersValue: Double?
        if liters == initial.liters, let record {
            litersValue = record.liters
        } else if !liters.trimmed.isEmpty {
            guard let value = NumberInput.parse(liters), value > 0 else {
                errorMessage = String(localized: "주유량은 0보다 큰 숫자로 적어\u{00A0}주세요.", bundle: .app)
                return
            }
            litersValue = Units.toLiters(value, f.units)
            guard litersValue! <= Limits.maxLiters else {
                errorMessage = String(localized: "주유량이 너무 큽니다.", bundle: .app)
                return
            }
        }

        var costValue: Int?
        if cost == initial.cost, let record {
            costValue = record.totalCost
        } else if !cost.trimmed.isEmpty {
            guard let value = NumberInput.parse(cost), value > 0 else {
                errorMessage = String(localized: "금액은 0보다 큰 숫자로 적어\u{00A0}주세요.", bundle: .app)
                return
            }
            costValue = Money.toMinor(value, currency)
            guard costValue! <= Limits.maxAmount else {
                errorMessage = String(localized: "금액이 너무 큽니다.", bundle: .app)
                return
            }
        }

        if !jumpConfirmed, OdometerCheck.looksBigJump(km, base: vehicle.odometer) {
            pendingJump = OdometerJump(from: vehicle.odometer, to: km)
            return
        }
        let day = DateOnly.string(from: date, timeZone: f.timeZone)
        let note = memo.nilIfBlank

        saving = true
        Task {
            defer { saving = false }
            do throws(APIError) {
                if let record {
                    var request = FuelRecordUpdateRequest()
                    if day != record.fueledAt { request.fueledAt = day }
                    if km != record.odometer { request.odometer = km }
                    if litersValue != record.liters {
                        if let litersValue { request.liters = litersValue } else { request.clearLiters = true }
                    }
                    if costValue != record.totalCost {
                        if let costValue { request.totalCost = costValue } else { request.clearTotalCost = true }
                    }
                    if note != record.memo { request.memo = note ?? "" }
                    if fullTank != record.fullTank { request.fullTank = fullTank }
                    _ = try await FuelAPI.update(vehicle.id, record.id, request)
                } else {
                    _ = try await FuelAPI.register(vehicle.id, .init(
                        fueledAt: day, odometer: km, liters: litersValue, totalCost: costValue, memo: note, fullTank: fullTank
                    ))
                }
                dismiss()
                onSaved()
            } catch {
                errorMessage = error.displayMessage
            }
        }
    }
}

/// 주유 한 줄. 안내는 서버가 판정한 것만(화면이 짐작하지 않음)
struct FuelRow: View {
    let record: FuelRecordResponse
    @Environment(\.formatter) private var f

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(f.date(record.fueledAt))
                    .type(.body)
                    .foregroundStyle(Odo.strong)
                if record.resetPoint {
                    Tag(text: String(localized: "연비 기준점", bundle: .app), symbol: "flag")
                }
                if record.efficiencySuspicious {
                    Tag(text: String(localized: "확인 필요", bundle: .app), emphasized: true)
                }
                if record.missingRecordSuspected {
                    Tag(text: String(localized: "기록 빠짐?", bundle: .app))
                }
                Spacer(minLength: 8)
                if let efficiency = record.efficiency {
                    Text(f.efficiency(efficiency, digits: 2))
                        .type(.body)
                        .fontWeight(.medium)
                        .foregroundStyle(Odo.strong)
                }
            }
            Text(facts)
                .type(.caption)
                .foregroundStyle(Odo.muted)
            ForEach(notes, id: \.self) { line in
                Text(line)
                    .type(.caption)
                    .foregroundStyle(Odo.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let memo = record.memo {
                Text(memo)
                    .type(.caption)
                    .foregroundStyle(Odo.foreground)
                    .lineLimit(2)
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }

    /// 주행거리 · 주유량 · 금액 · 구간 거리
    private var facts: String {
        var parts = [f.distance(record.odometer)]
        parts.append(record.liters.map(f.liters) ?? String(localized: "주유량 없음", bundle: .app))
        if let cost = record.totalCost { parts.append(f.money(cost, currency: record.currency)) }
        if let distance = record.distance { parts.append("+" + f.distance(distance)) }
        return parts.joined(separator: " · ")
    }

    private var notes: [String] {
        var list: [String] = []
        if !record.fullTank {
            list.append(String(localized: "가득 채우지 않음 · 다음 가득 주유의 연비에 합산", bundle: .app))
        }
        switch record.efficiencyGap {
        case "START_NOT_FULL":
            list.append(String(localized: "앞 주유를 가득 채웠는지 몰라 · 연비 계산 안 됨", bundle: .app))
        case "LITERS_UNKNOWN":
            list.append(String(localized: "구간에 주유량을 모르는 기록이 있어 · 연비 계산 안 됨", bundle: .app))
        default:
            break
        }
        if record.dateBeforePrevious {
            list.append(String(localized: "주행거리는 아래 기록보다 큰데 날짜가 더\u{00A0}이릅니다.\n날짜나 주행거리를 확인해\u{00A0}주세요.", bundle: .app))
        }
        return list
    }
}
