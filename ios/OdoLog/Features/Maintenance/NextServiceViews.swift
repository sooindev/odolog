import SwiftUI

/// 다음 정비 한 줄. 판정(지남·곧)은 서버 NextService
struct NextServiceRow: View {
    let service: NextServiceResponse
    @Environment(\.formatter) private var f

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(ServiceType.name(of: service.type), systemImage: ServiceType(rawValue: service.type)?.symbol ?? "wrench")
                    .font(.body.weight(.medium))
                Spacer()
                StatusBadge(overdue: service.overdue, dueSoon: service.dueSoon)
            }
            HStack(spacing: 6) {
                Text("다음")
                if let km = service.nextServiceOdometer {
                    Text(f.distance(km))
                }
                if service.nextServiceOdometer != nil && service.nextServiceDate != nil {
                    Text("또는")
                }
                if let date = service.nextServiceDate {
                    Text(f.date(date))
                }
            }
            .font(.caption)
            .foregroundStyle(service.overdue ? .red : .secondary)
            Text("마지막 \(f.date(service.lastServiceDate))\(service.lastServiceOdometer.map { " · " + f.distance($0) } ?? "")")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

/// 차량별 정비 주기. 비운 칸은 기본값
struct IntervalSheet: View {
    let vehicleId: String
    let service: NextServiceResponse
    let onSaved: () -> Void

    @Environment(\.formatter) private var f
    @Environment(\.dismiss) private var dismiss

    @State private var km = ""
    @State private var months = ""
    @State private var initialKm = ""
    @State private var saving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NumberField(title: "거리", text: $km, unit: f.units.distanceUnit, prompt: service.defaultIntervalKm.map { NumberInput.text(Units.fromKm(Double($0), f.units), digits: 0) } ?? "—")
                    NumberField(title: "기간", text: $months, unit: String(localized: "개월"), prompt: service.defaultIntervalMonths.map(String.init) ?? "—")
                } header: {
                    Text(ServiceType.name(of: service.type))
                } footer: {
                    VStack(alignment: .leading) {
                        Text("비워 두면 기본 주기를 씁니다. 둘 중 먼저 닿는 쪽이 기준입니다.")
                        FormError(message: errorMessage)
                    }
                }

                if service.customized {
                    Section {
                        Button("기본 주기로 되돌리기") { save(km: nil, months: nil) }
                    }
                }
            }
            .navigationTitle("정비 주기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장", action: submit).disabled(saving)
                }
            }
            .onAppear {
                km = service.customIntervalKm.map { NumberInput.text(Units.fromKm(Double($0), f.units), digits: 0) } ?? ""
                months = service.customIntervalMonths.map(String.init) ?? ""
                initialKm = km
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func submit() {
        errorMessage = nil
        var kmValue: Int?
        if km == initialKm {
            kmValue = service.customIntervalKm
        } else if !km.trimmed.isEmpty {
            guard let value = NumberInput.parse(km), value > 0 else {
                errorMessage = String(localized: "거리를 숫자로 적어 주세요.")
                return
            }
            kmValue = Units.toKm(value, f.units)
        }
        var monthValue: Int?
        if !months.trimmed.isEmpty {
            guard let value = Int(months.trimmed), value > 0 else {
                errorMessage = String(localized: "기간을 개월 수로 적어 주세요.")
                return
            }
            monthValue = value
        }
        if let kmValue, kmValue > Limits.maxIntervalKm {
            errorMessage = String(localized: "거리 주기가 너무 깁니다.")
            return
        }
        if let monthValue, monthValue > Limits.maxIntervalMonths {
            errorMessage = String(localized: "기간 주기가 너무 깁니다.")
            return
        }
        save(km: kmValue, months: monthValue)
    }

    private func save(km: Int?, months: Int?) {
        saving = true
        Task {
            defer { saving = false }
            do throws(APIError) {
                try await MaintenanceAPI.changeInterval(vehicleId, type: service.type, .init(intervalKm: km, intervalMonths: months))
                dismiss()
                onSaved()
            } catch {
                errorMessage = error.displayMessage
            }
        }
    }
}
