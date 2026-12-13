import SwiftUI
import Charts

/// 주유 기록 전체. 정렬은 서버 고정(주행거리 내림차순)
struct FuelListView: View {
    let vehicle: VehicleResponse

    @State private var records: [FuelRecordResponse] = []
    @State private var page = 0
    @State private var hasNext = false
    @State private var loaded = false
    @State private var error: APIError?
    @State private var editing: FuelRecordResponse?
    @State private var creating = false
    @State private var deleting: FuelRecordResponse?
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
                ContentUnavailableView("주유 기록이 없습니다", systemImage: "fuelpump")
            } else {
                List {
                    ForEach(records) { record in
                        Button { editing = record } label: { FuelRow(record: record) }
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
        .navigationTitle("주유 기록")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("주유 기록", systemImage: "plus") { creating = true }
            }
        }
        .task { await reload() }
        .refreshable { await reload() }
        .sheet(item: $editing) { record in
            FuelFormView(vehicle: vehicle, record: record) { Task { await reload() } }
        }
        .sheet(isPresented: $creating) {
            FuelFormView(vehicle: vehicle, record: nil) { Task { await reload() } }
        }
        .confirmationDialog("이 주유 기록을 삭제할까요?", isPresented: .constant(deleting != nil), titleVisibility: .visible, presenting: deleting) { record in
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
            let first = try await FuelAPI.list(vehicle.id, page: 0)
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
        guard let next = try? await FuelAPI.list(vehicle.id, page: page + 1) else { return }
        let known = Set(records.map(\.id))
        records += next.items.filter { !known.contains($0.id) }
        page += 1
        hasNext = next.hasNext
    }

    private func delete(_ record: FuelRecordResponse) {
        deleting = nil
        Task {
            do throws(APIError) {
                try await FuelAPI.delete(vehicle.id, record.id)
                // 앞뒤 기록의 연비가 바뀌므로 다시 읽음
                await reload()
            } catch {
                actionError = error.displayMessage
            }
        }
    }
}

/// 연비 요약. 평균·합계·추이 그래프·기준점
struct FuelSummarySection: View {
    let vehicleId: String
    let summary: FuelSummaryResponse
    let onChanged: () -> Void

    @Environment(\.formatter) private var f
    @State private var confirmReset = false
    @State private var actionError: String?

    var body: some View {
        Section {
            HStack {
                Metric(title: "평균 연비", value: summary.averageEfficiency.map(f.efficiency) ?? "—")
                Metric(
                    title: "유류비 합계",
                    value: summary.totalCost.map { f.money($0, currency: summary.currency) } ?? "—",
                    footnote: summary.otherCurrencyRecordCount > 0 ? String(localized: "다른 통화 \(f.count(summary.otherCurrencyRecordCount))건 제외") : nil
                )
            }
            HStack {
                Metric(title: "주유 횟수", value: f.count(summary.recordCount))
                Metric(title: "주유량 합계", value: summary.totalLiters.map(f.liters) ?? "—")
                Metric(title: "구간 거리", value: summary.totalDistance.map(f.distance) ?? "—")
            }

            if summary.trend.count >= 2 {
                Chart(summary.trend, id: \.fueledAt) { point in
                    LineMark(
                        x: .value("날짜", DateOnly.date(from: point.fueledAt, timeZone: f.timeZone) ?? Date()),
                        y: .value("연비", Units.fromKmPerLiter(point.efficiency, f.units))
                    )
                    .interpolationMethod(.monotone)
                    PointMark(
                        x: .value("날짜", DateOnly.date(from: point.fueledAt, timeZone: f.timeZone) ?? Date()),
                        y: .value("연비", Units.fromKmPerLiter(point.efficiency, f.units))
                    )
                }
                .chartYAxisLabel(f.units.efficiencyUnit)
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 140)
                .accessibilityLabel(Text("최근 구간 연비 추이"))
            }

            if summary.longSegmentCount + summary.excludedSegmentCount > 0 {
                Text("빠진 기록이 의심되거나 불가능한 값인 구간 \(f.count(summary.longSegmentCount + summary.excludedSegmentCount))개는 평균에서 뺐습니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if summary.resetPointId != nil {
                Button("초기화 해제") { setResetPoint(summary.resetPointId, on: false) }
            } else if summary.latestRecordId != nil {
                Button("연비 초기화") { confirmReset = true }
            }
        } header: {
            Text("연비")
        }
        .confirmationDialog("연비를 초기화할까요?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("연비 초기화") { setResetPoint(summary.latestRecordId, on: true) }
        } message: {
            Text("이후 가득 채운 주유부터 다시 계산합니다. 지난 기록은 지우지 않습니다.")
        }
        .alert("바꾸지 못했습니다", isPresented: .constant(actionError != nil)) {
            Button("확인") { actionError = nil }
        } message: {
            Text(actionError ?? "")
        }
    }

    private func setResetPoint(_ recordId: String?, on: Bool) {
        guard let recordId else { return }
        Task {
            do throws(APIError) {
                _ = try await FuelAPI.update(vehicleId, recordId, .init(resetPoint: on))
                onChanged()
            } catch {
                actionError = error.displayMessage
            }
        }
    }
}
