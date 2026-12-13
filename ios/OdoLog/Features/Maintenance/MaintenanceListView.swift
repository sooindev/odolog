import SwiftUI

/// 정비 이력 전체. 종류 필터, 쪽 단위로 더 읽기, 밀어서 삭제
struct MaintenanceListView: View {
    let vehicle: VehicleResponse

    @State private var filter: ServiceType?
    @State private var records: [MaintenanceRecordResponse] = []
    @State private var page = 0
    @State private var hasNext = false
    @State private var loaded = false
    @State private var error: APIError?
    @State private var editing: MaintenanceRecordResponse?
    @State private var creating = false
    @State private var deleting: MaintenanceRecordResponse?
    @State private var actionError: String?

    var body: some View {
        Group {
            if !loaded, let error {
                ContentUnavailableView {
                    Label("불러오지 못했습니다", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error.displayMessage)
                } actions: {
                    Button("다시 시도") { Task { await reload() } }
                }
            } else if !loaded {
                ProgressView()
            } else if records.isEmpty {
                ContentUnavailableView(filter == nil ? "정비 기록이 없습니다" : "이 종류의 기록이 없습니다", systemImage: "wrench.and.screwdriver")
            } else {
                List {
                    ForEach(records) { record in
                        Button { editing = record } label: { MaintenanceRow(record: record) }
                            .tint(.primary)
                            .swipeActions {
                                Button("삭제", role: .destructive) { deleting = record }
                            }
                    }
                    if hasNext {
                        Button("더 보기") { Task { await loadMore() } }
                    }
                }
            }
        }
        .navigationTitle("정비 이력")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker("종류", selection: $filter) {
                        Text("전체").tag(ServiceType?.none)
                        ForEach(ServiceType.allCases) { type in
                            Text(type.name).tag(ServiceType?.some(type))
                        }
                    }
                } label: {
                    Label("종류", systemImage: filter == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("정비 기록", systemImage: "plus") { creating = true }
            }
        }
        .task(id: filter) {
            loaded = false
            await reload()
        }
        .refreshable { await reload() }
        .sheet(item: $editing) { record in
            MaintenanceFormView(vehicle: vehicle, record: record) { Task { await reload() } }
        }
        .sheet(isPresented: $creating) {
            MaintenanceFormView(vehicle: vehicle, record: nil) { Task { await reload() } }
        }
        .confirmationDialog("이 정비 기록을 삭제할까요?", isPresented: .constant(deleting != nil), titleVisibility: .visible, presenting: deleting) { record in
            Button("삭제", role: .destructive) { delete(record) }
            Button("취소", role: .cancel) { deleting = nil }
        }
        .alert("삭제하지 못했습니다", isPresented: .constant(actionError != nil)) {
            Button("확인") { actionError = nil }
        } message: {
            Text(actionError ?? "")
        }
    }

    private func reload() async {
        do {
            let first = try await MaintenanceAPI.list(vehicle.id, page: 0, type: filter)
            records = first.items
            page = 0
            hasNext = first.hasNext
            loaded = true
            error = nil
        } catch .cancelled {
        } catch {
            self.error = error
        }
    }

    private func loadMore() async {
        guard let next = try? await MaintenanceAPI.list(vehicle.id, page: page + 1, type: filter) else { return }
        let known = Set(records.map(\.id))
        records += next.items.filter { !known.contains($0.id) }
        page += 1
        hasNext = next.hasNext
    }

    private func delete(_ record: MaintenanceRecordResponse) {
        deleting = nil
        Task {
            do throws(APIError) {
                try await MaintenanceAPI.delete(vehicle.id, record.id)
                records.removeAll { $0.id == record.id }
                await reload()
            } catch {
                actionError = error.displayMessage
            }
        }
    }
}
