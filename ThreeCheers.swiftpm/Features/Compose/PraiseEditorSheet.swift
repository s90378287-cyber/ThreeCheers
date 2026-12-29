import SwiftUI

/// 텍스트로 칭찬을 작성하는 시트.
///
/// `editing` 에 기록을 넘기면 수정 모드로 연다: 내용·카테고리가 채워진 채로 시작하고,
/// 저장하면 그 기록의 내용·카테고리만 바뀐다 (글·음성·빠른 기록 모두. 기록 방식과 남긴 시각은 그대로).
/// 취소하면 아무것도 바꾸지 않는다.
struct PraiseEditorSheet: View {
    @Environment(PraiseStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    /// 고치는 기록 (nil 이면 새 기록)
    private let original: PraiseEntry?

    @State private var content: String
    @State private var category: PraiseCategory?
    @FocusState private var isEditorFocused: Bool

    init(editing entry: PraiseEntry? = nil) {
        original = entry
        // 기본 칩으로 남긴 빠른 기록은 지금 앱 언어 문구로 보여 준다 (직접 쓴 글은 원문 그대로)
        _content = State(initialValue: entry?.displayContent ?? "")
        _category = State(initialValue: entry?.category)
    }

    private var isEditing: Bool { original != nil }

    private var trimmedContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 수정 모드에서 원래 기록과 달라졌는지
    private var hasChanges: Bool {
        guard let original else { return !trimmedContent.isEmpty }
        return trimmedContent != original.displayContent || category != original.category
    }

    private var canSave: Bool { !trimmedContent.isEmpty && hasChanges }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    editor
                    categoryPicker
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
            }
            .tcScreenBackground()
            .navigationTitle(isEditing ? String(localized: "뿌듯 수정", bundle: .l10n, locale: L10n.locale) : String(localized: "오늘의 뿌듯", bundle: .l10n, locale: L10n.locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                        .accessibilityIdentifier("editor.cancel")
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(isEditing ? String(localized: "수정한 내용 저장하기", bundle: .l10n, locale: L10n.locale) : String(localized: "뿌듯 저장하기", bundle: .l10n, locale: L10n.locale), action: save)
                    .buttonStyle(TCPrimaryButtonStyle())
                    .disabled(!canSave)
                    .accessibilityIdentifier("editor.save")
                    .padding(.horizontal, TCSpacing.screenHorizontal)
                    .padding(.vertical, TCSpacing.sm)
                    .background(TCColor.background)
            }
            .onAppear { isEditorFocused = true }
        }
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(hasChanges)
    }

    // MARK: - 하위 뷰

    private var editor: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text(isEditing ? String(localized: "이 뿌듯을 고쳐 볼까요?", bundle: .l10n, locale: L10n.locale) : String(localized: "오늘 어떤 순간이 나를 뿌듯하게 했나요?", bundle: .l10n, locale: L10n.locale))
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)

            if let original {
                editingNote(for: original)
            }

            ZStack(alignment: .topLeading) {
                if content.isEmpty {
                    Text("예: 피곤했지만 끝까지 해낸 나, 참 뿌듯해")
                        .font(TCFont.body)
                        .foregroundStyle(TCColor.inkDisabled)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                TextEditor(text: $content)
                    .font(TCFont.body)
                    .foregroundStyle(TCColor.ink)
                    .scrollContentBackground(.hidden)
                    .focused($isEditorFocused)
                    .frame(minHeight: 160)
                    .accessibilityLabel("뿌듯 기록 내용")
                    .accessibilityIdentifier("editor.text")
                    .onChange(of: content) { _, newValue in
                        if newValue.count > PraiseEntry.maxContentLength {
                            content = String(newValue.prefix(PraiseEntry.maxContentLength))
                        }
                    }
            }
            .padding(TCSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .fill(TCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .stroke(isEditorFocused ? TCColor.accentMid : TCColor.divider, lineWidth: 1)
            )

            HStack {
                Spacer()
                Text("\(content.count) / \(PraiseEntry.maxContentLength)")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .monospacedDigit()
            }
        }
    }

    /// 수정 모드 안내: 언제 어떤 방식으로 남긴 기록인지, 무엇이 바뀌는지
    private func editingNote(for entry: PraiseEntry) -> some View {
        Label {
            Text("\(TCDateFormat.dayWithWeekday(entry.createdAt)) \(TCDateFormat.time(entry.createdAt))에 \(sourcePhrase(entry.source)) 남긴 기록이에요. 내용과 카테고리만 바뀌어요.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: entry.source.systemImage)
        }
        .font(TCFont.caption)
        .foregroundStyle(TCColor.inkSecondary)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("editor.editingNote")
    }

    private func sourcePhrase(_ source: EntrySource) -> String {
        switch source {
        case .text: return String(localized: "글로", bundle: .l10n, locale: L10n.locale)
        case .voice: return String(localized: "음성으로", bundle: .l10n, locale: L10n.locale)
        case .quick: return String(localized: "빠른 뿌듯으로", bundle: .l10n, locale: L10n.locale)
        }
    }

    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack {
                Text("카테고리")
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Text("선택")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: TCSpacing.xs) {
                    ForEach(PraiseCategory.allCases) { item in
                        Button {
                            category = (category == item) ? nil : item
                        } label: {
                            CategoryChip(category: item, isSelected: category == item)
                        }
                        .buttonStyle(TCPressableStyle())
                        .accessibilityAddTraits(category == item ? .isSelected : [])
                        .accessibilityIdentifier("editor.category.\(item.rawValue)")
                    }
                }
                .padding(.vertical, TCSpacing.xxs)
            }
        }
    }

    // MARK: - 동작

    private func save() {
        let saved: Bool
        if let original {
            // 글을 그대로 두고 카테고리만 바꾸면 저장된 원문(다른 언어의 기본 칩 문구일 수 있음)을 그대로 둔다
            let content = trimmedContent == original.displayContent ? original.content : trimmedContent
            saved = store.update(original, content: content, category: category)
        } else {
            saved = store.add(content: trimmedContent, category: category, source: .text)
        }
        if saved { dismiss() }
    }
}

#Preview {
    Text("미리보기")
        .sheet(isPresented: .constant(true)) {
            PraiseEditorSheet()
                .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        }
}
