import SwiftUI

/// 캘린더 화면: 칭찬을 남긴 날을 점으로 표시하고, 날짜를 누르면 그날의 기록을 보여 준다.
struct PraiseCalendarView: View {
    @Environment(PraiseStore.self) private var store
    @State private var displayedMonth: Date = .now
    @State private var selectedDate: Date = .now
    /// 길게 눌러 '수정'을 고른 기록. 값이 있으면 글 작성 시트를 수정 모드로 연다.
    @State private var editingEntry: PraiseEntry?

    private var calendar: Calendar { store.calendar }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    VStack(alignment: .leading, spacing: TCSpacing.xs) {
                        Text("CALENDAR")
                            .font(TCFont.eyebrow)
                            .tracking(TCFont.eyebrowTracking)
                            .foregroundStyle(TCColor.accent)
                        Text("뿌듯 캘린더")
                            .font(TCFont.display)
                            .foregroundStyle(TCColor.ink)
                    }

                    TCCard {
                        VStack(spacing: TCSpacing.sm) {
                            monthHeader
                            weekdayHeader
                            dayGrid
                            monthSummary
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
            .sheet(item: $editingEntry) { entry in
                PraiseEditorSheet(editing: entry)
                    .environment(store)
            }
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
        .foregroundStyle(TCColor.accent)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(Array(MonthGrid.weekdaySymbols(calendar: calendar).enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(TCFont.caption.weight(.semibold))
                    .foregroundStyle(TCColor.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("calendar.weekday")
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
                        entryCount: store.entryCount(on: day)
                    ) {
                        selectedDate = day
                    }
                } else {
                    Color.clear.frame(height: 46)
                }
            }
        }
    }

    /// "이번 달 12일 동안 뿌듯 34개" — 한 달을 모아 보는 맛을 더한다.
    private var monthSummary: some View {
        let entries = store.entries(in: monthInterval)
        let recordedDays = Set(entries.map { calendar.startOfDay(for: $0.createdAt) }).count
        let isThisMonth = calendar.isDate(displayedMonth, equalTo: .now, toGranularity: .month)
        let name = isThisMonth ? String(localized: "이번 달", bundle: .l10n, locale: L10n.locale) : String(localized: "\(TCDateFormat.monthName(calendar.component(.month, from: displayedMonth)))", bundle: .l10n, locale: L10n.locale)
        let text = entries.isEmpty
            ? String(localized: "\(name)에는 아직 기록이 없어요", bundle: .l10n, locale: L10n.locale)
            : String(localized: "\(name) \(recordedDays)일 기록 · 뿌듯 \(entries.count)개", bundle: .l10n, locale: L10n.locale)

        return Text(text)
            .font(TCFont.caption)
            .foregroundStyle(TCColor.inkSecondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .accessibilityIdentifier("calendar.monthSummary")
    }

    private var monthInterval: DateInterval {
        calendar.dateInterval(of: .month, for: displayedMonth)
            ?? DateInterval(start: displayedMonth, duration: 0)
    }

    private var selectedDaySection: some View {
        let entries = store.entries(on: selectedDate)

        return VStack(alignment: .leading, spacing: TCSpacing.sm) {
            HStack {
                Text(TCDateFormat.dayWithWeekday(selectedDate))
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                Spacer()
                if !entries.isEmpty {
                    Text("길게 눌러 수정·삭제")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }

            if entries.isEmpty {
                TCCard {
                    TCEmptyState(
                        systemImage: "calendar",
                        title: String(localized: "이날은 기록이 없어요", bundle: .l10n, locale: L10n.locale),
                        message: String(localized: "뿌듯을 남긴 날에는 날짜 아래 배지가 채워져요.", bundle: .l10n, locale: L10n.locale)
                    )
                }
            } else {
                ForEach(entries) { entry in
                    PraiseRow(entry: entry)
                        .praiseRowMenu(onEdit: { editingEntry = entry }, onDelete: { store.delete(entry) })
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
    let entryCount: Int
    let action: () -> Void

    private var level: DayBadgeLevel { DayBadgeLevel(count: entryCount) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text("\(dayNumber)")
                    .font(TCFont.callout.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? .white : TCColor.ink)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(isSelected ? TCColor.accent : Color.clear)
                    )
                    .overlay(
                        Circle().stroke(isToday && !isSelected ? TCColor.accentMid : Color.clear, lineWidth: 1.5)
                    )
                DayBadge(level: level)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// UI 테스트가 "뿌듯 기록 있음" 이라는 말을 찾는다. 형식을 바꾸지 않는다.
    private var accessibilityLabel: String {
        var parts = [String(localized: "\(dayNumber)일", bundle: .l10n, locale: L10n.locale)]
        if isToday { parts.append(String(localized: "오늘", bundle: .l10n, locale: L10n.locale)) }
        if entryCount > 0 {
            parts.append(String(localized: "뿌듯 기록 있음", bundle: .l10n, locale: L10n.locale))
            parts.append(String(localized: "\(entryCount)개", bundle: .l10n, locale: L10n.locale))
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    PraiseCalendarView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
}
