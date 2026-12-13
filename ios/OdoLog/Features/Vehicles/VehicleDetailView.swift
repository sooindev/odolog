import SwiftUI

/// 차량 상세. 새 기록 적기 → 자동 계산(다음 정비·연비) → 내 기록 순(웹과 같은 묶음)
struct VehicleDetailView: View {
    let vehicleId: String

    struct Detail {
        var vehicle: VehicleResponse
        var nextServices: [NextServiceResponse]
        var fuel: FuelSummaryResponse
        var maintenance: Page<MaintenanceRecordResponse>
        var fuelRecords: Page<FuelRecordResponse>
    }

    enum Sheet: Identifiable {
        case odometer, editVehicle, newMaintenance, newFuel
        case editMaintenance(MaintenanceRecordResponse)
        case editFuel(FuelRecordResponse)
        case interval(NextServiceResponse)

        var id: String {
            switch self {
            case .odometer: return "odometer"
            case .editVehicle: return "editVehicle"
            case .newMaintenance: return "newMaintenance"
            case .newFuel: return "newFuel"
            case let .editMaintenance(record): return "m" + record.id
            case let .editFuel(record): return "f" + record.id
            case let .interval(service): return "i" + service.type
            }
        }
    }

    @Environment(\.formatter) private var f
    @Environment(\.dismiss) private var dismiss

    @State private var loader = Loader<Detail>()
    @State private var sheet: Sheet?
    @State private var confirmDelete = false
    @State private var actionError: String?

    var body: some View {
        LoadStateView(loader: loader, retry: reload) { detail in
            content(detail)
        }
        .navigationTitle(loader.value?.vehicle.plateNumber ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if loader.value != nil {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("차량 정보 수정", systemImage: "pencil") { sheet = .editVehicle }
                        Button("차량 삭제", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    } label: {
                        Label("더 보기", systemImage: "ellipsis.circle")
                    }
                }
            }
        }
        .task { await reload() }
        .refreshable { await reload() }
        .sheet(item: $sheet) { sheet in
            if let vehicle = loader.value?.vehicle {
                sheetView(sheet, vehicle: vehicle)
            }
        }
        .confirmationDialog("이 차량을 삭제할까요?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("차량과 모든 기록 삭제", role: .destructive, action: deleteVehicle)
        } message: {
            Text("정비 이력과 주유 기록이 모두 지워지고 되돌릴 수 없습니다. 먼저 내 정보에서 내보내기를 해 두면 나중에 가져올 수 있습니다.")
        }
        .alert("처리하지 못했습니다", isPresented: .constant(actionError != nil)) {
            Button("확인") { actionError = nil }
        } message: {
            Text(actionError ?? "")
        }
    }

    @ViewBuilder
    private func content(_ detail: Detail) -> some View {
        let vehicle = detail.vehicle
        List {
            // 차량과 주행거리
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(vehicle.displayName)
                        .font(.headline)
                    if let year = vehicle.modelYear {
                        Text("\(String(year))년식")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text(f.distance(vehicle.odometer))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .padding(.top, 4)
                }
                Button("주행거리 갱신", systemImage: "gauge.with.dots.needle.67percent") { sheet = .odometer }
            }

            // 새 기록 적기
            Section("새 기록 적기") {
                Button("정비 기록", systemImage: "wrench.and.screwdriver") { sheet = .newMaintenance }
                Button("주유 기록", systemImage: "fuelpump") { sheet = .newFuel }
            }

            // 자동 계산
            Section {
                if detail.nextServices.isEmpty {
                    Text("정비 기록을 적으면 종류마다 다음 정비 시점을 계산합니다.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(detail.nextServices) { service in
                        Button { sheet = .interval(service) } label: { NextServiceRow(service: service) }
                            .tint(.primary)
                    }
                }
            } header: {
                Text("다음 정비")
            } footer: {
                if !detail.nextServices.isEmpty {
                    Text("줄을 누르면 이 차의 정비 주기를 바꿀 수 있습니다.")
                }
            }

            if detail.fuel.recordCount > 0 {
                FuelSummarySection(vehicleId: vehicleId, summary: detail.fuel) { Task { await reload() } }
            }

            // 내 기록
            Section {
                if detail.maintenance.items.isEmpty {
                    Text("아직 정비 기록이 없습니다.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(detail.maintenance.items) { record in
                        Button { sheet = .editMaintenance(record) } label: { MaintenanceRow(record: record) }
                            .tint(.primary)
                    }
                }
                if detail.maintenance.totalElements > detail.maintenance.items.count {
                    NavigationLink("정비 이력 전체 \(f.count(detail.maintenance.totalElements))건") {
                        MaintenanceListView(vehicle: vehicle)
                    }
                } else if !detail.maintenance.items.isEmpty {
                    NavigationLink("정비 이력 관리") { MaintenanceListView(vehicle: vehicle) }
                }
            } header: {
                Text("정비 이력")
            }

            Section {
                if detail.fuelRecords.items.isEmpty {
                    Text("아직 주유 기록이 없습니다.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(detail.fuelRecords.items) { record in
                        Button { sheet = .editFuel(record) } label: { FuelRow(record: record) }
                            .tint(.primary)
                    }
                }
                if detail.fuelRecords.totalElements > detail.fuelRecords.items.count {
                    NavigationLink("주유 기록 전체 \(f.count(detail.fuelRecords.totalElements))건") {
                        FuelListView(vehicle: vehicle)
                    }
                } else if !detail.fuelRecords.items.isEmpty {
                    NavigationLink("주유 기록 관리") { FuelListView(vehicle: vehicle) }
                }
            } header: {
                Text("주유 기록")
            }
        }
    }

    @ViewBuilder
    private func sheetView(_ sheet: Sheet, vehicle: VehicleResponse) -> some View {
        let refresh = { Task { await reload() } }
        switch sheet {
        case .odometer:
            OdometerSheet(vehicle: vehicle) { _ in _ = refresh() }
        case .editVehicle:
            VehicleFormView(mode: .edit(vehicle)) { _ in _ = refresh() }
        case .newMaintenance:
            MaintenanceFormView(vehicle: vehicle, record: nil) { _ = refresh() }
        case let .editMaintenance(record):
            MaintenanceFormView(vehicle: vehicle, record: record) { _ = refresh() }
        case .newFuel:
            FuelFormView(vehicle: vehicle, record: nil) { _ = refresh() }
        case let .editFuel(record):
            FuelFormView(vehicle: vehicle, record: record) { _ = refresh() }
        case let .interval(service):
            IntervalSheet(vehicleId: vehicleId, service: service) { _ = refresh() }
        }
    }

    /// 다섯 조회를 함께. 기록 하나가 주행거리·다음 정비·연비를 같이 바꿈
    private func reload() async {
        await loader.load {
            async let vehicle = VehiclesAPI.fetch(vehicleId)
            async let next = MaintenanceAPI.nextServices(vehicleId)
            async let fuel = FuelAPI.summary(vehicleId)
            async let maintenance = MaintenanceAPI.list(vehicleId, page: 0, type: nil, size: 5)
            async let fuelRecords = FuelAPI.list(vehicleId, page: 0, size: 5)
            return try await Detail(
                vehicle: vehicle,
                nextServices: next,
                fuel: fuel,
                maintenance: maintenance,
                fuelRecords: fuelRecords
            )
        }
    }

    private func deleteVehicle() {
        Task {
            do throws(APIError) {
                try await VehiclesAPI.delete(vehicleId)
                dismiss()
            } catch {
                actionError = error.displayMessage
            }
        }
    }
}
