import AppIntents
import WidgetKit

// '위젯 편집' 선택지(WidgetConfigurationIntent)와 빠른 뿌듯 버튼(AppIntent).
// App Intents 는 화면에 보이는 이름을 미리 읽어 두기 때문에, 이름은 모두 글자 그대로(리터럴) 적는다.

// MARK: - 선택지

/// 위젯 테마
enum WidgetThemeOption: String, AppEnum {
    case app, lilac, pink, blue, mint, lemon

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "위젯 테마"
    static var caseDisplayRepresentations: [WidgetThemeOption: DisplayRepresentation] = [
        .app: "앱 테마 따르기",
        .lilac: "라일락",
        .pink: "연핑크",
        .blue: "연블루",
        .mint: "연두",
        .lemon: "레몬",
    ]

    var choice: WidgetThemeChoice { WidgetThemeChoice(rawValue: rawValue) ?? .app }
}

/// 누를 때 열릴 화면
enum WidgetTapOption: String, AppEnum {
    case write, home, garden

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "누를 때 열릴 화면"
    static var caseDisplayRepresentations: [WidgetTapOption: DisplayRepresentation] = [
        .write: "바로 쓰기",
        .home: "홈",
        .garden: "이달의 정원",
    ]

    var target: WidgetTapTarget { WidgetTapTarget(rawValue: rawValue) ?? .write }
}

/// 빠른 뿌듯 칩 (QuickPraiseChip.all 의 8가지, 같은 순서·같은 id)
enum WidgetChipOption: String, AppEnum {
    case water, task, walk, rest, wake, held, kind, learn

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "빠른 칩"
    static var caseDisplayRepresentations: [WidgetChipOption: DisplayRepresentation] = [
        .water: "물 한 잔 마심",
        .task: "할 일 1개 끝냄",
        .walk: "운동·산책함",
        .rest: "제때 쉼",
        .wake: "일찍 일어남",
        .held: "감정 참고 넘김",
        .kind: "친절했음",
        .learn: "새로 배움",
    ]
}

// MARK: - 위젯 편집

/// 위젯 공통: 테마와 누를 때 열릴 화면
protocol PpudutConfigIntent: WidgetConfigurationIntent {
    var themeOption: WidgetThemeOption { get }
    var tapOption: WidgetTapOption { get }
    /// 빠른 칩 세 자리 (빠른 뿌듯 위젯만)
    var chipIDs: [String] { get }
}

extension PpudutConfigIntent {
    var chipIDs: [String] { [] }
}

/// 오늘의 뿌듯 (작은 · 중간 '오늘의 기록 3줄')
struct TodayWidgetIntent: PpudutConfigIntent {
    static var title: LocalizedStringResource = "오늘의 뿌듯"
    static var description = IntentDescription("위젯 색과 누를 때 열릴 화면을 골라요.")

    @Parameter(title: "위젯 테마", default: .app)
    var theme: WidgetThemeOption

    @Parameter(title: "누를 때 열릴 화면", default: .write)
    var tap: WidgetTapOption

    var themeOption: WidgetThemeOption { theme }
    var tapOption: WidgetTapOption { tap }
}

/// 빠른 뿌듯 (중간): 칩 1 · 2 · 3번
struct QuickWidgetIntent: PpudutConfigIntent {
    static var title: LocalizedStringResource = "빠른 뿌듯"
    static var description = IntentDescription("위젯 색, 빠른 칩 세 개, 누를 때 열릴 화면을 골라요.")

    @Parameter(title: "위젯 테마", default: .app)
    var theme: WidgetThemeOption

    @Parameter(title: "빠른 칩 1번", default: .water)
    var chip1: WidgetChipOption

    @Parameter(title: "빠른 칩 2번", default: .task)
    var chip2: WidgetChipOption

    @Parameter(title: "빠른 칩 3번", default: .walk)
    var chip3: WidgetChipOption

    @Parameter(title: "누를 때 열릴 화면", default: .write)
    var tap: WidgetTapOption

    var themeOption: WidgetThemeOption { theme }
    var tapOption: WidgetTapOption { tap }
    var chipIDs: [String] { [chip1.rawValue, chip2.rawValue, chip3.rawValue] }
}

/// 이달의 정원 (작은 '이달의 꽃' · 중간)
struct GardenWidgetIntent: PpudutConfigIntent {
    static var title: LocalizedStringResource = "이달의 정원"
    static var description = IntentDescription("위젯 색과 누를 때 열릴 화면을 골라요.")

    @Parameter(title: "위젯 테마", default: .app)
    var theme: WidgetThemeOption

    @Parameter(title: "누를 때 열릴 화면", default: .garden)
    var tap: WidgetTapOption

    var themeOption: WidgetThemeOption { theme }
    var tapOption: WidgetTapOption { tap }
}

/// 잠금 화면 (색은 시스템이 정하므로 열릴 화면만)
struct LockWidgetIntent: PpudutConfigIntent {
    static var title: LocalizedStringResource = "잠금 화면 뿌듯"
    static var description = IntentDescription("누를 때 열릴 화면을 골라요.")

    @Parameter(title: "누를 때 열릴 화면", default: .write)
    var tap: WidgetTapOption

    var themeOption: WidgetThemeOption { .app }
    var tapOption: WidgetTapOption { tap }
}

// MARK: - 빠른 뿌듯 버튼

/// 빠른 뿌듯 위젯의 칩: 앱을 열지 않고 바로 남긴다.
/// 위젯 확장은 앱 저장소를 열지 않으므로 App Group 우편함에 넣고 위젯 숫자를 바로 올린다.
/// 앱이 다음에 열릴 때 우편함의 기록을 실제 기록(빠른 기록)으로 옮긴다.
struct QuickPraiseIntent: AppIntent {
    static var title: LocalizedStringResource = "빠른 뿌듯 남기기"
    static var description = IntentDescription("고른 칩의 문장을 오늘의 뿌듯으로 남겨요.")
    static var openAppWhenRun: Bool = false
    static var isDiscoverable: Bool = false

    @Parameter(title: "칩")
    var chipID: String

    init() {}

    init(chipID: String) {
        self.chipID = chipID
    }

    func perform() async throws -> some IntentResult {
        WidgetQuickPraiseInbox.record(chipID: chipID)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
