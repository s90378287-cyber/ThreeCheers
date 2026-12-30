import Foundation
import Observation
import UserNotifications

/// 알림 예약 창구. 앱에서는 시스템 알림 센터, 자체 점검에서는 메모리 안의 가짜 창구를 쓴다.
protocol ReminderScheduling: AnyObject {
    func authorizationStatus() async -> UNAuthorizationStatus
    func requestAuthorization() async throws -> Bool
    func add(_ request: UNNotificationRequest) async throws
    func removePendingRequests(withIdentifiers identifiers: [String])
    func pendingRequests() async -> [UNNotificationRequest]
}

/// 실제 기기의 알림 센터
final class SystemReminderScheduler: ReminderScheduling {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// 자동 UI 테스트용(DEBUG): `-grantNotifications YES` 면 시스템 권한 대화상자 없이 '허용'으로 본다.
    /// (대화상자에서 직접 '허용'을 눌러 켜지는 동작은 2026-12-16 실행 49790475411 에서 확인했다.
    ///  실제 알림이 오는지는 기기에서 확인해야 한다.)
    private var testGrant: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "grantNotifications")
        #else
        return false
        #endif
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        if testGrant { return .authorized }
        return await center.notificationSettings().authorizationStatus
    }

    func requestAuthorization() async throws -> Bool {
        if testGrant { return true }
        return try await center.requestAuthorization(options: [.alert, .sound])
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await center.add(request)
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func pendingRequests() async -> [UNNotificationRequest] {
        await center.pendingNotificationRequests()
    }
}

/// '기록 알림' 설정과 실제 알림 예약.
///
/// - 매일 정한 시각(기본 밤 9시 30분)에 하루 한 번 로컬 알림을 띄운다.
///   "오늘 물 한 잔 마신 것도 뿌듯해요. 10초만 눌러 볼까요?"
/// - 서버 없이 기기 안에서만 예약한다(`UNCalendarNotificationTrigger`, repeats: true).
/// - 알림 권한은 사용자가 설정에서 스위치를 켤 때 한 번만 요청한다. (앱을 열 때 묻지 않음)
///   거부되었으면 스위치를 다시 끄고, 설정 앱에서 켜는 방법을 안내한다.
///
/// 값은 `UserDefaults` 에 저장되어 앱을 다시 켜도 유지된다.
/// 화면·테스트에서는 `ReminderSettings.shared` 를 쓴다.
@Observable
final class ReminderSettings {
    static let shared = ReminderSettings()

    /// 예약하는 알림의 식별자 (다시 예약할 때 같은 것을 지우고 새로 넣는다)
    static let requestIdentifier = "ppudut.reminder.daily"

    /// 알림 권한 상태
    enum Authorization {
        case unknown
        case granted
        case denied
    }

    private enum Key {
        static let enabled = "ppudut.reminder.enabled"
        static let hour = "ppudut.reminder.hour"
        static let minute = "ppudut.reminder.minute"
    }

    private(set) var isEnabled: Bool
    private(set) var hour: Int
    private(set) var minute: Int
    private(set) var authorization: Authorization = .unknown
    /// 사용자에게 보여 줄 안내 (권한이 꺼져 있거나 예약에 실패했을 때)
    private(set) var warning: String?
    /// 권한 요청·예약이 진행 중인지
    private(set) var isBusy = false
    /// 알림 센터에 실제로 예약되어 있는 시각 ("오후 9:30"). 예약이 없으면 nil.
    /// 설정 값이 아니라 예약된 알림을 읽은 값이라, 끄면 nil · 시간을 바꾸면 새 시각이 된다.
    private(set) var scheduledTimeText: String?

    @ObservationIgnored private let scheduler: ReminderScheduling
    @ObservationIgnored private let defaults: UserDefaults

    init(scheduler: ReminderScheduling = SystemReminderScheduler(), defaults: UserDefaults = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults

        #if DEBUG
        // 자동 UI 테스트용: `-resetReminder YES` 로 켜면 저장된 알림 설정(켜짐·시간)을 지우고 기본값으로 시작한다.
        // (다시 시도하는 테스트가 앞 시도에서 바꾼 시간을 이어받지 않게. 가짜 기록은 만들지 않는다.)
        if UserDefaults.standard.bool(forKey: "resetReminder") {
            defaults.removeObject(forKey: Key.enabled)
            defaults.removeObject(forKey: Key.hour)
            defaults.removeObject(forKey: Key.minute)
        }
        #endif

        let enabled = defaults.bool(forKey: Key.enabled)
        var hour = ReminderTime.defaultHour
        var minute = ReminderTime.defaultMinute
        if defaults.object(forKey: Key.hour) != nil {
            hour = min(max(defaults.integer(forKey: Key.hour), 0), 23)
        }
        if defaults.object(forKey: Key.minute) != nil {
            minute = min(max(defaults.integer(forKey: Key.minute), 0), 59)
        }

        // 모든 저장 속성을 채운다.
        isEnabled = enabled
        self.hour = hour
        self.minute = minute
    }

    /// "오후 9:30"
    var timeText: String {
        ReminderTime.text(hour: hour, minute: minute)
    }

    /// 시간 선택 화면에 보여 줄 Date
    func timeAsDate() -> Date {
        ReminderTime.date(hour: hour, minute: minute)
    }

    // MARK: - 앱 시작

    /// 앱을 켤 때 부른다. 권한 상태만 새로 읽고, 이미 켜 둔 알림이 있으면 예약을 다시 맞춘다.
    /// (권한을 새로 묻지 않는다 — 묻는 것은 사용자가 스위치를 켤 때뿐)
    @MainActor
    func activateOnLaunch() async {
        await refreshAuthorization()
        if isEnabled, authorization == .granted {
            try? await schedule()
        } else if !isEnabled {
            // 꺼 둔 상태면 남아 있는 예약이 없게 한 번 더 지운다
            scheduler.removePendingRequests(withIdentifiers: [Self.requestIdentifier])
        }
        await refreshScheduled()
    }

    // MARK: - 설정 변경

    @MainActor
    func setEnabled(_ enabled: Bool) async {
        guard !isBusy else { return }

        guard enabled else {
            isEnabled = false
            warning = nil
            persistEnabled(false)
            scheduler.removePendingRequests(withIdentifiers: [Self.requestIdentifier])
            scheduledTimeText = nil
            return
        }

        isBusy = true
        defer { isBusy = false }

        let granted = await requestAuthorizationIfNeeded()
        guard granted else {
            authorization = .denied
            isEnabled = false
            persistEnabled(false)
            warning = String(localized: "알림 권한이 꺼져 있어요. 아이폰 설정 앱 > 뿌듯 > 알림에서 허용해 주세요.", bundle: .l10n, locale: L10n.locale)
            return
        }

        authorization = .granted
        warning = nil
        isEnabled = true
        persistEnabled(true)

        do {
            try await schedule()
        } catch {
            warning = String(localized: "알림을 예약하지 못했어요. 잠시 후 다시 시도해 주세요.", bundle: .l10n, locale: L10n.locale)
        }
        await refreshScheduled()
    }

    @MainActor
    func setTime(hour: Int, minute: Int) async {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return }
        self.hour = hour
        self.minute = minute
        defaults.set(hour, forKey: Key.hour)
        defaults.set(minute, forKey: Key.minute)
        guard isEnabled else { return }
        do {
            try await schedule()
        } catch {
            warning = String(localized: "알림을 예약하지 못했어요. 잠시 후 다시 시도해 주세요.", bundle: .l10n, locale: L10n.locale)
        }
        await refreshScheduled()
    }

    /// 시스템 설정에서 권한을 껐는지 다시 확인한다. (설정 화면을 열 때 부른다)
    @MainActor
    func refreshAuthorization() async {
        authorization = Self.authorization(of: await scheduler.authorizationStatus())
        if authorization == .denied {
            warning = isEnabled ? String(localized: "알림 권한이 꺼져 있어요. 아이폰 설정 앱 > 뿌듯 > 알림에서 허용해 주세요.", bundle: .l10n, locale: L10n.locale) : nil
        } else if authorization == .granted {
            warning = nil
        }
    }

    /// 지금 예약되어 있는 '기록 알림' 요청 (없으면 nil)
    func pendingReminder() async -> UNNotificationRequest? {
        await scheduler.pendingRequests().first { $0.identifier == Self.requestIdentifier }
    }

    /// 마지막 예약 시도 결과 (DEBUG 화면의 접근성 문구에만 붙여 자동 테스트 실패 원인을 남긴다)
    private(set) var diagnostic = ""

    /// 알림 센터에 실제로 예약된 시각을 다시 읽는다 (설정 화면의 '예약 상태' 줄)
    @MainActor
    func refreshScheduled() async {
        var pending = await pendingReminder()
        // 방금 지우고 다시 넣은 예약은 알림 센터에 조금 늦게 보일 수 있어, 켜져 있을 때만 잠깐 다시 읽는다
        var retries = 0
        while pending == nil && isEnabled && retries < 3 {
            try? await Task.sleep(nanoseconds: 300_000_000)
            pending = await pendingReminder()
            retries += 1
        }
        guard let trigger = pending?.trigger as? UNCalendarNotificationTrigger,
              let hour = trigger.dateComponents.hour, let minute = trigger.dateComponents.minute
        else {
            scheduledTimeText = nil
            if isEnabled {
                let ids = await scheduler.pendingRequests().map(\.identifier)
                let status = await scheduler.authorizationStatus().rawValue
                diagnostic += " · auth \(status) · pending \(ids)"
            }
            return
        }
        scheduledTimeText = ReminderTime.text(hour: hour, minute: minute)
    }

    // MARK: - 내부

    private func persistEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Key.enabled)
    }

    private func requestAuthorizationIfNeeded() async -> Bool {
        switch await scheduler.authorizationStatus() {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        default:
            do {
                return try await scheduler.requestAuthorization()
            } catch {
                return false
            }
        }
    }

    @MainActor
    private func schedule() async throws {
        let request = Self.makeRequest(hour: hour, minute: minute)
        // 같은 식별자를 지우고 새로 넣는다 (예약은 늘 하나)
        scheduler.removePendingRequests(withIdentifiers: [Self.requestIdentifier])
        do {
            try await scheduler.add(request)
            diagnostic = "add ok \(hour):\(minute)"
        } catch {
            diagnostic = "add error \((error as NSError).domain) \((error as NSError).code)"
            throw error
        }
    }

    /// 매일 그 시각에 울리는 '기록 알림' 요청
    static func makeRequest(hour: Int, minute: Int) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "오늘의 뿌듯", bundle: .l10n, locale: L10n.locale)
        content.body = String(localized: "오늘 물 한 잔 마신 것도 뿌듯해요. 10초만 눌러 볼까요?", bundle: .l10n, locale: L10n.locale)
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: ReminderTime.dateComponents(hour: hour, minute: minute),
            repeats: true
        )
        return UNNotificationRequest(
            identifier: requestIdentifier,
            content: content,
            trigger: trigger
        )
    }

    private static func authorization(of status: UNAuthorizationStatus) -> Authorization {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return .granted
        case .denied:
            return .denied
        default:
            return .unknown
        }
    }
}
