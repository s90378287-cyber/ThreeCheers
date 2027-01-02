import Foundation
import SwiftData

/// SwiftData 에 저장되는 칭찬 기록.
///
/// 화면과 Store 는 이 클래스를 직접 쓰지 않고 `PraiseEntry` 로 변환해서 다룬다.
///
/// 나중에 CloudKit(iCloud) 동기화를 붙일 수 있도록 미리 지키는 규칙
/// - 모든 속성에 기본값이 있거나 옵셔널이다.
/// - `@Attribute(.unique)` 를 쓰지 않는다.
/// - enum 은 rawValue(String) 로 저장한다.
///
/// ⚠️ 속성 이름·타입을 바꾸면 기존 사용자 데이터 이전(마이그레이션)이 필요하다.
///    바꾸기 전에 VersionedSchema 도입을 먼저 검토한다.
@Model
final class PraiseRecord {
    var id: UUID = UUID()
    var content: String = ""
    var categoryRawValue: String?
    /// 1.2 나만의 카테고리 id. 옵셔널 새 속성이라 SwiftData 가벼운(lightweight) 마이그레이션으로 예전 기록은 nil 이 된다.
    /// 기존 속성(`categoryRawValue` 등)의 이름·타입은 바꾸지 않는다.
    var customCategoryRawValue: String?
    var sourceRawValue: String = "text"
    var audioFileName: String?
    var transcript: String?
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(entry: PraiseEntry) {
        self.id = entry.id
        self.content = entry.content
        self.categoryRawValue = entry.category?.rawValue
        self.customCategoryRawValue = entry.customCategoryID
        self.sourceRawValue = entry.source.rawValue
        self.audioFileName = entry.audioFileName
        self.transcript = entry.transcript
        self.createdAt = entry.createdAt
        self.updatedAt = entry.updatedAt
    }

    /// 수정 내용을 반영한다. (id·createdAt 은 바꾸지 않는다)
    func apply(_ entry: PraiseEntry) {
        content = entry.content
        categoryRawValue = entry.category?.rawValue
        customCategoryRawValue = entry.customCategoryID
        sourceRawValue = entry.source.rawValue
        audioFileName = entry.audioFileName
        transcript = entry.transcript
        updatedAt = entry.updatedAt
    }

    var entry: PraiseEntry {
        PraiseEntry(
            id: id,
            content: content,
            category: categoryRawValue.flatMap { PraiseCategory(rawValue: $0) },
            customCategoryID: customCategoryRawValue,
            source: EntrySource(rawValue: sourceRawValue) ?? .text,
            audioFileName: audioFileName,
            transcript: transcript,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
