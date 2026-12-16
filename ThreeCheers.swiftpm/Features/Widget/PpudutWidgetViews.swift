import SwiftUI

// 홈 화면 위젯 「뿌듯」의 화면 (작은 크기 · 중간 크기).
// 위젯 확장(ThreeCheersWidget/PpudutWidget)과 앱 설정의 위젯 미리보기가 같은 화면을 쓴다.
// 색은 지금 테마의 토큰, 꽃은 TCFlowerPainter 그림. 숫자는 모두 WidgetSnapshot(실제 기록) 값이다.

/// 작은 위젯: 오늘의 뿌듯 N개 + 오늘 날짜 + 짧은 응원 + 오늘의 꽃
struct PpudutSmallWidgetView: View {
    let snapshot: WidgetSnapshot
    var now: Date = .now

    var body: some View {
        let flower = snapshot.flower()
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                Text("오늘의 뿌듯")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.accent)
                Spacer(minLength: 0)
                GardenPlotView(flower: flower, count: snapshot.todayCount, seed: 3)
                    .frame(width: 34, height: 34)
            }
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(snapshot.todayCount)")
                    .font(TCFont.number)
                    .foregroundStyle(TCColor.ink)
                Text("개")
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.inkSecondary)
            }
            Text(TCDateFormat.dayWithWeekday(now))
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
            Spacer(minLength: 0)
            Text(WidgetSnapshot.cheer(todayCount: snapshot.todayCount))
                .font(TCFont.caption)
                .foregroundStyle(TCColor.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("오늘의 뿌듯 \(snapshot.todayCount)개. \(TCDateFormat.dayWithWeekday(now)). \(WidgetSnapshot.cheer(todayCount: snapshot.todayCount))")
    }
}

/// 중간 위젯: 이번 달 미니 정원 + 이번 달 N일 기록
struct PpudutMediumWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let flower = snapshot.flower()
        HStack(spacing: TCSpacing.sm) {
            VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                Text("\(snapshot.month())월의 정원")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.accent)
                Text(flower.label)
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text("이번 달 \(snapshot.recordedDays)일 기록")
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Text("뿌듯 \(snapshot.monthTotal)개 · 오늘 \(snapshot.todayCount)개")
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
            }
            .frame(maxWidth: 112, maxHeight: .infinity, alignment: .topLeading)

            PpudutMiniGarden(snapshot: snapshot, flower: flower)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(snapshot.month())월의 정원, \(flower.label). 이번 달 \(snapshot.recordedDays)일 기록, 뿌듯 \(snapshot.monthTotal)개")
    }
}

/// 위젯용 작은 달 정원: 기록한 날은 꽃(개수만큼 크게), 없는 날은 작은 흙 점
private struct PpudutMiniGarden: View {
    let snapshot: WidgetSnapshot
    let flower: GardenFlower

    var body: some View {
        let cells: [Int?] = Array(repeating: nil, count: snapshot.leadingBlanks) + snapshot.monthDayCounts.map { Optional($0) }
        let rows = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<min($0 + 7, cells.count)]) }
        let garden = TCFlowerPalette.garden()
        VStack(spacing: 1) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 1) {
                    ForEach(0..<7, id: \.self) { column in
                        let value = column < rows[rowIndex].count ? rows[rowIndex][column] : nil
                        ZStack {
                            if let count = value {
                                if count > 0 {
                                    FlowerHeadView(flower: flower, openness: count >= 3 ? 1 : (count == 2 ? 0.8 : 0.55))
                                        .scaleEffect(count >= 3 ? 1 : (count == 2 ? 0.82 : 0.64))
                                } else {
                                    Circle()
                                        .fill(garden.soil)
                                        .frame(width: 5, height: 5)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .padding(TCSpacing.xxs)
        .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(garden.ground))
    }
}

/// 위젯 바탕: 테마 파스텔 그라데이션
struct PpudutWidgetBackground: View {
    var body: some View {
        LinearGradient(colors: [TCColor.accentSoft, TCColor.background], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
