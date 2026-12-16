import SwiftUI

/// 캘린더 화면: 칭찬을 남긴 날을 점으로 표시하고, 날짜를 누르면 그날의 기록을 보여 준다.
struct PraiseCalendarView: View {
    @Environment(PraiseStore.self) private var store
    @State private var displayedMonth: Date = .now
    @State private var selectedDate: Date = .now

    private var calendar: Calendar { store.calendar }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    VStack(alignment: .leading, spacing: TCSpacing.xs) {
                        Text("CALENDAR")
                            .font(TCFont.eyebrow)
                            .tracking(TCFont.eyebrowTracking)
                            .foregroundStyle(TCColor.lavenderDeep)
                        Text("뿌듯 캘린더")
                            .font(TCFont.display)
                            .foregroundStyle(TCColor.ink)
                    }

                    TCCard {
                        VStack(spacing: TCSpacing.sm) {
                            monthHeader
                            weekdayHeader
                            dayGrid
                        }
                    }

                    selectedDaySection
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
                .padding(.bottom, TCSpacing.xl)
            }
            .tcScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - 하위 뷰

    private var monthHeader: some View {
        HStack {
            Button { moveMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("이전 달")

            Spacer()
            Text(TCDateFormat.yearMonth(displayedMonth))
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)
            Spacer()

            Button { moveMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("다음 달")
        }
        .foregroundStyle(TCColor.lavenderDeep)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(Array(MonthGrid.weekdaySymbols(calendar: calendar).enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(TCFont.caption.weight(.semibold))
                    .foregroundStyle(TCColor.inkSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var dayGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        let days = MonthGrid.days(for: displayedMonth, calendar: calendar)

        return LazyVGrid(columns: columns, spacing: TCSpacing.xs) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                if let day {
                    DayCell(
                        dayNumber: calendar.component(.day, from: day),
                        isToday: calendar.isDateInToday(day),
                        isSelected: calendar.isDate(day, inSameDayAs: selectedDate),
                        hasEntries: store.hasEntries(on: day)
                    ) {
                        selectedDate = day
                    }
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    private var selectedDaySection: some View {
        let entries = store.entries(on: selectedDate)

        return VStack(alignment: .leading, spacing: TCSpacing.sm) {
            Text(TCDateFormat.dayWithWeekday(selectedDate))
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)

            if entries.isEmpty {
                TCCard {
                    TCEmptyState(
                        systemImage: "calendar",
                        title: "이날은 기록이 없어요",
                        message: "뿌듯을 남긴 날에는 날짜 아래에 점이 표시돼요."
                    )
                }
            } else {
                ForEach(entries) { entry in
                    PraiseRow(entry: entry)
                }
            }
        }
    }

    // MARK: - 동작

    private func moveMonth(by value: Int) {
        if let next = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = next
        }
    }
}

/// 달력의 날짜 한 칸
private struct DayCell: View {
    let dayNumber: Int
    let isToday: Bool
    let isSelected: Bool
    let hasEntries: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text("\(dayNumber)")
                    .font(TCFont.callout.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : TCColor.ink)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(isSelected ? TCColor.lavenderDeep : Color.clear)
                    )
                    .overlay(
                        Circle().stroke(isToday && !isSelected ? TCColor.lavender : Color.clear, lineWidth: 1.5)
                    )
                Circle()
                    .fill(hasEntries ? TCColor.peachDeep : Color.clear)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(dayNumber)일\(isToday ? ", 오늘" : "")\(hasEntries ? ", 뿌듯 기록 있음" : "")")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    PraiseCalendarView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
}
