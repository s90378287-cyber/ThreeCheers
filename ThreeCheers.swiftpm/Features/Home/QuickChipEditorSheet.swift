import SwiftUI

/// 빠른 뿌듯 칩 만들기 · 수정 시트.
///
/// - 칩 문구: 공백 포함 최대 15자, 다른 칩과 같은 문구는 안 됨 (띄어쓰기·대소문자 무시)
/// - 작은 아이콘·색은 고르지 않아도 된다 (기본: 별 아이콘 · 지금 테마 색)
/// - 수정할 때는 아래에 '이 칩 지우기'(직접 만든 칩) / '이 칩 숨기기'(기본 칩)가 있다.
struct QuickChipEditorSheet: View {
    enum Mode: Identifiable {
        case add
        case edit(QuickPraiseChip)

        var id: String {
            switch self {
            case .add: return "add"
            case .edit(let chip): return "edit-" + chip.id
            }
        }
    }

    let mode: Mode

    @Environment(QuickChipStore.self) private var chipStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var symbol: String?
    @State private var tintRaw: String?
    @State private var didLoad = false
    @State private var actionNotice: String?
    @FocusState private var titleFocused: Bool

    private var editingChip: QuickPraiseChip? {
        if case .edit(let chip) = mode { return chip }
        return nil
    }

    /// 지금 입력의 문제 (빈 칸은 저장 버튼만 막고 안내는 하지 않는다)
    private var problem: QuickChipStore.TitleProblem? {
        chipStore.problem(with: title, excluding: editingChip?.id)
    }

    private var previewChip: QuickPraiseChip {
        let shown = QuickChipStore.normalizedTitle(title)
        return QuickPraiseChip(id: editingChip?.id ?? "preview",
                               title: shown.isEmpty ? String(localized: "칩 문구", bundle: .l10n, locale: L10n.locale) : shown,
                               category: editingChip?.category,
                               symbol: symbol, tintRaw: tintRaw)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    titleField
                    previewRow
                    symbolPicker
                    tintPicker
                    if let editingChip {
                        removeButton(for: editingChip)
                    }
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.vertical, TCSpacing.md)
            }
            .tcScreenBackground()
            .navigationTitle(editingChip == nil ? String(localized: "빠른 칩 만들기", bundle: .l10n, locale: L10n.locale) : String(localized: "빠른 칩 수정", bundle: .l10n, locale: L10n.locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                        .accessibilityIdentifier("quickChipEditor.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }
                        .disabled(problem != nil)
                        .accessibilityIdentifier("quickChipEditor.save")
                }
            }
        }
        .presentationDetents([.large])
        .onAppear(perform: load)
    }

    // MARK: - 입력

    private var titleField: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("칩 문구")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            TextField("예: 책 10쪽 읽음", text: $title)
                .font(TCFont.body)
                .focused($titleFocused)
                .submitLabel(.done)
                .onSubmit { if problem == nil { save() } }
                .padding(TCSpacing.sm)
                .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(TCColor.surface))
                .overlay(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).stroke(TCColor.accentBorder, lineWidth: 1))
                .accessibilityIdentifier("quickChipEditor.title")
                .onChange(of: title) { _, newValue in
                    // 15자를 넘게 쓰면 넘친 글자는 받지 않는다
                    if newValue.count > QuickPraiseChip.titleLimit {
                        title = String(newValue.prefix(QuickPraiseChip.titleLimit))
                    }
                }
            HStack(alignment: .firstTextBaseline) {
                if let problem, problem != .empty {
                    Text(problem.message)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.secondaryStrong)
                        .accessibilityIdentifier("quickChipEditor.error")
                } else {
                    Text("누르면 이 문구 그대로 오늘의 뿌듯으로 남아요.")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
                Spacer(minLength: TCSpacing.xs)
                Text("\(title.count)/\(QuickPraiseChip.titleLimit)")
                    .font(TCFont.caption.monospacedDigit())
                    .foregroundStyle(TCColor.inkSecondary)
                    .accessibilityLabel("\(title.count)자, 최대 \(QuickPraiseChip.titleLimit)자")
                    .accessibilityIdentifier("quickChipEditor.count")
            }
        }
    }

    private var previewRow: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("미리보기")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            QuickChipCapsule(chip: previewChip)
                .frame(maxWidth: 180)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("quickChipEditor.preview")
        }
    }

    private var symbolPicker: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("작은 아이콘 (선택)")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: TCSpacing.xs), count: 6), spacing: TCSpacing.xs) {
                ForEach(QuickChipStyle.symbols, id: \.self) { option in
                    let selected = (symbol ?? defaultSymbol) == option
                    Button {
                        symbol = option == defaultSymbol ? nil : option
                    } label: {
                        Image(systemName: option)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(selected ? Color.white : TCColor.accent)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(Circle().fill(selected ? TCColor.accent : TCColor.accentSoft))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(QuickChipStyle.symbolName(option))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("quickChipEditor.symbol.\(option)")
                }
            }
        }
    }

    /// 기본 칩은 처음 카테고리 아이콘, 새 칩은 별
    private var defaultSymbol: String {
        editingChip?.category?.systemImage ?? QuickChipStyle.defaultSymbol
    }

    private var tintPicker: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("색 (선택)")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            HStack(spacing: TCSpacing.xs) {
                tintSwatch(raw: nil, title: String(localized: "테마 색", bundle: .l10n, locale: L10n.locale), fill: TCColor.accentSoft, stroke: TCColor.accent)
                ForEach(AppTheme.allCases) { theme in
                    tintSwatch(raw: theme.rawValue, title: theme.title,
                               fill: theme.palette.accentSoft, stroke: theme.palette.accent)
                }
            }
            Text("고르지 않으면 지금 테마 색을 따라가요.")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
        }
    }

    private func tintSwatch(raw: String?, title: String, fill: Color, stroke: Color) -> some View {
        let selected = tintRaw == raw
        return Button {
            tintRaw = raw
        } label: {
            VStack(spacing: TCSpacing.xxs) {
                Circle()
                    .fill(fill)
                    .overlay(Circle().stroke(stroke, lineWidth: selected ? 3 : 1.2))
                    .overlay {
                        if selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(stroke)
                        }
                    }
                    .frame(width: 34, height: 34)
                Text(title)
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("quickChipEditor.tint.\(raw ?? "theme")")
    }

    // MARK: - 지우기 · 숨기기

    @ViewBuilder
    private func removeButton(for chip: QuickPraiseChip) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Button(role: .destructive) {
                let done = chip.isBuiltIn ? chipStore.setHidden(true, id: chip.id) : chipStore.delete(id: chip.id)
                if done {
                    dismiss()
                } else {
                    actionNotice = String(localized: "빠른 칩은 하나 이상 남겨 둬야 해요.", bundle: .l10n, locale: L10n.locale)
                }
            } label: {
                Label(chip.isBuiltIn ? String(localized: "이 칩 숨기기", bundle: .l10n, locale: L10n.locale) : String(localized: "이 칩 지우기", bundle: .l10n, locale: L10n.locale),
                      systemImage: chip.isBuiltIn ? "eye.slash" : "trash")
                    .font(TCFont.callout.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, TCSpacing.sm)
                    .background(RoundedRectangle(cornerRadius: TCRadius.button, style: .continuous).fill(TCColor.surfaceMuted))
            }
            .buttonStyle(.plain)
            .foregroundStyle(TCColor.secondaryStrong)
            .accessibilityIdentifier("quickChipEditor.remove")

            Text(actionNotice ?? (chip.isBuiltIn
                 ? String(localized: "기본 칩은 숨겨 둘 수 있어요. 설정 > 빠른 뿌듯 칩 관리에서 다시 보이게 할 수 있어요.", bundle: .l10n, locale: L10n.locale)
                 : String(localized: "이미 이 칩으로 남긴 기록은 지워지지 않아요.", bundle: .l10n, locale: L10n.locale)))
                .font(TCFont.caption)
                .foregroundStyle(actionNotice == nil ? TCColor.inkSecondary : TCColor.secondaryStrong)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 불러오기 · 저장

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        if let chip = editingChip.flatMap({ chipStore.chip(id: $0.id) }) ?? editingChip {
            title = chip.title
            symbol = chip.symbol
            tintRaw = chip.tintRaw
        } else {
            titleFocused = true
        }
    }

    private func save() {
        let result: Result<QuickPraiseChip, QuickChipStore.TitleProblem>
        if let editingChip {
            result = chipStore.update(id: editingChip.id, title: title, symbol: symbol, tintRaw: tintRaw)
        } else {
            result = chipStore.add(title: title, symbol: symbol, tintRaw: tintRaw)
        }
        if case .success = result { dismiss() }
    }
}

#Preview {
    QuickChipEditorSheet(mode: .add)
        .environment(QuickChipStore.shared)
}
