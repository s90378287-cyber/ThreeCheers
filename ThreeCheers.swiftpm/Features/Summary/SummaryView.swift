import SwiftUI

/// 결산 화면: 이번 주 / 이번 달 기록을 실제 데이터로 집계한다.
struct SummaryView: View {
    enum Period: String, CaseIterable, Identifiable {
        case week, month
        var id: String { rawValue }
        var title: String { self == .week ? "이번 주" : "이번 달" }
        var component: Calendar.Component { self == .week ? .weekOfYear : .month }
    }

    @Environment(PraiseStore.self) private var store
    @State private var period: Period = .week

    private var entries: [PraiseEntry] {
        guard let interval = store.calendar.dateInterval(of: period.component, for: .now) else { return [] }
        return store.entries(in: interval)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    VStack(alignment: .leading, spacing: TCSpacing.xs) {
                        Text("SUMMARY")
                            .font(TCFont.eyebrow)
                            .tracking(TCFont.eyebrowTracking)
                            .foregroundStyle(TCColor.lavenderDeep)
                        Text("나의 칭찬 결산")
                            .font(TCFont.display)
                            .foregroundStyle(TCColor.ink)
                    }

                    Picker("기간", selection: $period) {
                        ForEach(Period.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if entries.isEmpty {
                        TCCard {
                            TCEmptyState(
                                systemImage: "chart.bar",
                                title: "\(period.title) 기록이 아직 없어요",
                                message: "칭찬을 남기면 여기에서 모아 볼 수 있어요."
                            )
                        }
                    } else {
                        statsRow
                        CategoryBreakdownCard(entries: entries)
                    }
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
                .padding(.bottom, TCSpacing.xl)
            }
            .tcScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var statsRow: some View {
        let recordedDays = Set(entries.map { store.calendar.startOfDay(for: $0.createdAt) }).count

        return HStack(spacing: TCSpacing.sm) {
            StatTile(title: "칭찬 수", value: entries.count, unit: "개", tone: TCColor.lavenderSoft)
            StatTile(title: "기록한 날", value: recordedDays, unit: "일", tone: TCColor.peachSoft)
        }
    }
}

/// 숫자 하나를 크게 보여 주는 타일
private struct StatTile: View {
    let title: String
    let value: Int
    let unit: String
    let tone: Color

    var body: some View {
        TCCard(background: tone) {
            VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                Text(title)
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.inkSecondary)
                HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xxs) {
                    Text("\(value)")
                        .font(TCFont.number)
                        .foregroundStyle(TCColor.ink)
                    Text(unit)
                        .font(TCFont.headline)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// 카테고리별 분포 막대
private struct CategoryBreakdownCard: View {
    let entries: [PraiseEntry]

    private var rows: [(label: String, count: Int)] {
        var result: [(label: String, count: Int)] = PraiseCategory.allCases.compactMap { category in
            let count = entries.filter { $0.category == category }.count
            return count > 0 ? (label: category.label, count: count) : nil
        }
        let uncategorized = entries.filter { $0.category == nil }.count
        if uncategorized > 0 {
            result.append((label: "미분류", count: uncategorized))
        }
        return result.sorted { $0.count > $1.count }
    }

    var body: some View {
        let maxCount = rows.map(\.count).max() ?? 1

        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                Text("카테고리별")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)

                ForEach(rows, id: \.label) { row in
                    HStack(spacing: TCSpacing.sm) {
                        Text(row.label)
                            .font(TCFont.callout)
                            .foregroundStyle(TCColor.ink)
                            .frame(width: 72, alignment: .leading)
                        GeometryReader { proxy in
                            Capsule()
                                .fill(TCColor.lavender)
                                .frame(width: max(8, proxy.size.width * CGFloat(row.count) / CGFloat(maxCount)))
                        }
                        .frame(height: 10)
                        Text("\(row.count)")
                            .font(TCFont.callout.weight(.semibold))
                            .foregroundStyle(TCColor.inkSecondary)
                            .monospacedDigit()
                            .frame(minWidth: 24, alignment: .trailing)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(row.label) \(row.count)개")
                    .accessibilityIdentifier("summary.category")
                }
            }
        }
    }
}

#Preview {
    SummaryView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
}
