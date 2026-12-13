import SwiftUI

/// 차량 탭. 등록 순 최신부터, 지남·곧 수 표시(서버 계산)
struct VehicleListView: View {
    @Environment(\.formatter) private var f
    @Environment(AppRouter.self) private var router

    @State private var vehicles: [VehicleResponse] = []
    @State private var page = 0
    @State private var hasNext = false
    @State private var loaded = false
    @State private var error: APIError?
    @State private var registering = false

    var body: some View {
        @Bindable var router = router
        return NavigationStack(path: $router.vehiclePath) {
            content
                .navigationTitle("내 차량")
                .navigationDestination(for: VehicleRoute.self) { route in
                    VehicleDetailView(vehicleId: route.id)
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("차량 등록", systemImage: "plus") { registering = true }
                    }
                }
                .sheet(isPresented: $registering) {
                    VehicleFormView(mode: .register) { saved in
                        router.vehiclePath.append(VehicleRoute(id: saved.id))
                    }
                }
                .task { await reload() }
                .refreshable { await reload() }
        }
    }

    @ViewBuilder
    private var content: some View {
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
        } else if vehicles.isEmpty {
            ContentUnavailableView {
                Label("등록된 차량이 없습니다", systemImage: "car")
            } description: {
                Text("타고 있는 차를 지금 계기판 주행거리와 함께 등록하세요.")
            } actions: {
                Button("차량 등록") { registering = true }
                    .buttonStyle(.borderedProminent)
            }
        } else {
            List {
                ForEach(vehicles) { vehicle in
                    NavigationLink(value: VehicleRoute(id: vehicle.id)) {
                        VehicleRow(vehicle: vehicle)
                    }
                }
                if hasNext {
                    Button("더 보기") { Task { await loadMore() } }
                }
            }
        }
    }

    private func reload() async {
        do {
            let first = try await VehiclesAPI.list(page: 0)
            vehicles = first.items
            page = 0
            hasNext = first.hasNext
            loaded = true
            error = nil
        } catch {
            if case .cancelled = error.api { return }
            self.error = error.api
        }
    }

    private func loadMore() async {
        guard let next = try? await VehiclesAPI.list(page: page + 1) else { return }
        // 그 사이 등록된 차로 쪽이 밀려도 같은 차가 두 번 안 보이게
        let known = Set(vehicles.map(\.id))
        vehicles += next.items.filter { !known.contains($0.id) }
        page += 1
        hasNext = next.hasNext
    }
}

struct VehicleRow: View {
    let vehicle: VehicleResponse
    @Environment(\.formatter) private var f

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(vehicle.plateNumber)
                    .font(.headline)
                StatusBadge(overdue: (vehicle.overdueServiceCount ?? 0) > 0, dueSoon: (vehicle.dueSoonServiceCount ?? 0) > 0)
            }
            Text(vehicle.displayName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                Text(f.distance(vehicle.odometer))
                    .monospacedDigit()
                if let overdue = vehicle.overdueServiceCount, overdue > 0 {
                    Text("· 지난 정비 \(f.count(overdue))건")
                        .foregroundStyle(.red)
                }
                if let soon = vehicle.dueSoonServiceCount, soon > 0 {
                    Text("· 곧 할 정비 \(f.count(soon))건")
                        .foregroundStyle(.orange)
                }
            }
            .font(.caption)
        }
        .padding(.vertical, 2)
    }
}
