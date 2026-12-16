import SwiftUI

/// 캘린더 날짜 아래에 붙는 배지.
///
/// 그날 남긴 개수가 1개 → 작은 동그라미, 2개 → 조금 큰 동그라미, 3개 이상 → 반짝이.
/// 칸 높이는 늘 같게 두어 달력 줄이 흔들리지 않는다.
struct DayBadge: View {
    let level: DayBadgeLevel

    var body: some View {
        ZStack {
            switch level {
            case .none:
                Color.clear
            case .one:
                Circle()
                    .fill(TCColor.heatLevels[1])
                    .frame(width: 6, height: 6)
            case .two:
                Circle()
                    .fill(TCColor.heatLevels[2])
                    .frame(width: 10, height: 10)
            case .many:
                Image(systemName: "sparkle")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(TCColor.heatLevels[3])
            }
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 12) {
        DayBadge(level: .none)
        DayBadge(level: .one)
        DayBadge(level: .two)
        DayBadge(level: .many)
    }
    .padding()
    .background(TCColor.surface)
}
