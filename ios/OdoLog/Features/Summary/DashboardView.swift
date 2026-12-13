import SwiftUI
import Charts

/// 홈. 0대면 등록 권유, 아니면 요약(계산은 서버, GET /api/summary 한 번)
struct DashboardView: View {
    @Environment(AuthStore.self) private var auth
    @Environment(\.formatter) private var f

    @State private var path = NavigationPath()
    @State private var loader = Loader<HomeSummary>()
    @State private var registering = false

    var body: some View {
        NavigationStack(path: $path) {
            LoadStateView(loader: loader, retry: reload) { summary in
                if summary.vehicleCount == 0 {
                    ContentUnavailableView {
                        Label("첫 차량을 등록하세요", systemImage: "car")
                    } description: {
                        Text("지금 계기판 주행거리와 함께 등록하면 정비 시점과 연비를 대신 계산합니다.")
                    } actions: {
                        Button("차량 등록") { registering = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    content(summary)
                }
            }
            .navigationTitle(auth.user.map { String(localized: "\($0.nickname)님의 차고") } ?? "")
            .navigationDestination(for: VehicleRoute.self) { route in
                VehicleDetailView(vehicleId: route.id)
            }
            .sheet(isPresented: $registering) {
                VehicleFormView(mode: .register) { saved in
                    path.append(VehicleRoute(id: saved.id))
                }
            }
            .task { await reload() }
            .refreshable { await reload() }
        }
    }

    private func reload() async {
        await loader.load { try await SummaryAPI.fetch() }
    }

    @ViewBuilder
    private func content(_ s: HomeSummary) -> some View {
        List {
            if !s.upcoming.isEmpty {
                Section {
                    ForEach(s.upcoming) { item in
                        NavigationLink(value: VehicleRoute(id: item.vehicleId)) {
                            UpcomingRow(item: item)
                        }
                    }
                } header: {
                    Text("다가오는 정비")
                } footer: {
                    if s.upcomingTotal > s.upcoming.count {
                        Text("급한 순으로 \(f.count(s.upcoming.count))건만 보입니다. 전체 \(f.count(s.upcomingTotal))건")
                    }
                }
            }

            Section {
                HStack {
                    Metric(title: "유지비 합계", value: f.money(s.totalCost, currency: s.currency))
                    Metric(title: "기록", value: String(localized: "\(f.count(s.recordCount))건"))
                }
                HStack {
                    Metric(title: "정비", value: f.money(s.maintenanceCost, currency: s.currency))
                    Metric(title: "주유", value: f.money(s.fuelCost, currency: s.currency))
                }
                Metric(title: "주행거리", value: f.distance(s.totalOdometer), footnote: s.vehicleCount > 1 ? String(localized: "전체 차량 합계") : nil)
                if s.otherCurrencyRecordCount > 0 {
                    Text("다른 통화로 적은 기록 \(f.count(s.otherCurrencyRecordCount))건은 금액 합계에서 뺐습니다.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("한눈에")
            }

            Section("월별 유지비") {
                MonthlyCostChart(monthly: s.monthly, currency: s.currency)
                    .frame(height: 180)
                    .padding(.vertical, 4)
            }

            if !s.byType.isEmpty {
                Section("정비 종류별") {
                    ForEach(s.byType) { item in
                        HStack {
                            Text(ServiceType.name(of: item.type))
                            Spacer()
                            Text(item.pricedCount == 0 ? String(localized: "금액 모름") : f.money(item.cost, currency: s.currency))
                                .monospacedDigit()
                                .foregroundStyle(item.pricedCount == 0 ? .secondary : .primary)
                            Text("\(f.count(item.count))건")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 36, alignment: .trailing)
                        }
                    }
                }
            }

            Section("차량") {
                ForEach(s.vehicles) { line in
                    NavigationLink(value: VehicleRoute(id: line.id)) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(line.plateNumber).font(.headline)
                                StatusBadge(overdue: line.overdueServiceCount > 0, dueSoon: line.dueSoonServiceCount > 0)
                            }
                            Text("\(line.manufacturer) \(line.modelName)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            HStack(spacing: 6) {
                                Text(f.distance(line.odometer))
                                if let efficiency = line.averageEfficiency {
                                    Text("· \(f.efficiency(efficiency))")
                                }
                                Text("· 정비 \(f.count(line.maintenanceCount))건")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
                Button("차량 등록", systemImage: "plus") { registering = true }
            }

            if !s.recent.isEmpty {
                Section("최근 기록") {
                    ForEach(s.recent) { item in
                        NavigationLink(value: VehicleRoute(id: item.vehicleId)) {
                            RecentRow(item: item)
                        }
                    }
                }
            }
        }
    }
}

private struct UpcomingRow: View {
    let item: HomeSummary.UpcomingService
    @Environment(\.formatter) private var f

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(ServiceType.name(of: item.type))
                    .font(.body.weight(.medium))
                StatusBadge(overdue: item.overdue, dueSoon: item.dueSoon)
                Spacer()
                Text(item.vehicleName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(remaining)
                .font(.caption)
                .foregroundStyle(item.overdue ? .red : .secondary)
        }
    }

    /// 남은(지난) 양. 지났으면 지난 기준만, 아니면 둘 다 "또는" 으로(웹 UpcomingServices 와 같은 규칙)
    private var remaining: String {
        let km = item.remainingKm
        let days = item.remainingDays
        if item.overdue {
            var parts: [String] = []
            if let km, km < 0 { parts.append(f.distance(-km)) }
            if let days, days < 0 { parts.append(duration(-days)) }
            return parts.isEmpty ? String(localized: "오늘이 교환 시점") : String(localized: "\(parts.joined(separator: " · ")) 지남")
        }
        var parts: [String] = []
        if let km { parts.append(f.distance(km)) }
        if let days { parts.append(duration(days)) }
        guard !parts.isEmpty else { return "" }
        return String(localized: "\(parts.joined(separator: String(localized: " 또는 "))) 남음")
    }

    /// 2주 미만은 일, 두 달 미만은 주, 2년 미만은 개월
    private func duration(_ days: Int) -> String {
        if days < 14 { return String(localized: "\(f.count(days))일") }
        if days < 60 { return String(localized: "\(f.count(Int((Double(days) / 7).rounded())))주") }
        if days < 730 { return String(localized: "\(f.count(Int((Double(days) / 30.44).rounded())))개월") }
        return String(localized: "\(f.count(days / 365))년")
    }
}

private struct RecentRow: View {
    let item: HomeSummary.RecentActivity
    @Environment(\.formatter) private var f

    var body: some View {
        HStack {
            Image(systemName: item.kind == "FUEL" ? "fuelpump" : (item.type.flatMap { ServiceType(rawValue: $0)?.symbol } ?? "wrench"))
                .foregroundStyle(.secondary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.kind == "FUEL" ? String(localized: "주유") : ServiceType.name(of: item.type ?? "OTHER"))
                Text("\(f.date(item.date)) · \(item.vehicleName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if let cost = item.cost {
                Text(f.money(cost, currency: item.currency))
                    .monospacedDigit()
            } else if let liters = item.liters {
                Text(f.liters(liters))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// 월별 정비·주유 쌓은 막대. 12칸(빈 달 포함, 서버가 채움)
struct MonthlyCostChart: View {
    let monthly: [HomeSummary.MonthlyCost]
    let currency: String
    @Environment(\.formatter) private var f

    var body: some View {
        Chart {
            ForEach(monthly) { month in
                BarMark(
                    x: .value("월", f.month(month.month)),
                    y: .value("정비", Money.fromMinor(month.maintenanceCost, currency))
                )
                .foregroundStyle(by: .value("종류", String(localized: "정비")))
                BarMark(
                    x: .value("월", f.month(month.month)),
                    y: .value("주유", Money.fromMinor(month.fuelCost, currency))
                )
                .foregroundStyle(by: .value("종류", String(localized: "주유")))
            }
        }
        .chartForegroundStyleScale([String(localized: "정비"): Color.primary, String(localized: "주유"): Color.secondary])
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(amount.formatted(.number.notation(.compactName).locale(f.locale)))
                    }
                }
            }
        }
        .accessibilityLabel(Text("최근 12개월 월별 유지비"))
    }
}
