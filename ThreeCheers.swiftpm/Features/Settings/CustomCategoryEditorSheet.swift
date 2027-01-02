import SwiftUI

/// 나만의 카테고리 만들기 · 수정 시트 (설정 > 나만의 카테고리, 기록 작성의 '＋ 새 카테고리').
///
/// - 이름: 공백 포함 8자, 기본 6종·다른 나만의 카테고리와 같은 이름은 안 됨 (띄어쓰기·대소문자 무시)
/// - 아이콘 24개 중 하나, 색 8개 중 하나 (`TCColor.categoryTint`)
/// - 수정할 때는 아래에 '이 카테고리 숨기기'가 있다. 숨겨도 예전 기록의 이름·아이콘·색은 그대로다.
struct CustomCategoryEditorSheet: View {
    enum Mode: Identifiable {
        case add
        case edit(CustomCategory)

        var id: String {
            switch self {
            case .add: return "add"
            case .edit(let category): return "edit-" + category.id
            }
        }
    }

    let mode: Mode
    /// 저장한 뒤 부른다 (기록 작성 시트는 새 카테고리를 바로 고른다)
    var onSaved: ((CustomCategory) -> Void)? = nil

    @Environment(CustomCategoryStore.self) private var categoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var symbol = CustomCategory.symbols[0]
    @State private var tint = 0
    @State private var didLoad = false
    @State private var saveProblem: CustomCategoryStore.CategoryProblem?
    @FocusState private var titleFocused: Bool

    private var editing: CustomCategory? {
        if case .edit(let category) = mode { return category }
        return nil
    }

    /// 지금 입력의 문제 (빈 칸은 저장 버튼만 막고 안내는 하지 않는다)
    private var problem: CustomCategoryStore.CategoryProblem? {
        categoryStore.problem(title: title, symbol: symbol, tint: tint, excluding: editing?.id)
    }

    private var previewItem: PraiseCategoryItem {
        let shown = CustomCategoryStore.normalizedTitle(title)
        return .custom(CustomCategory(id: editing?.id ?? "c-preview",
                                      title: shown.isEmpty ? String(localized: "카테고리 이름", bundle: .l10n, locale: L10n.locale) : shown,
                                      symbol: symbol, tintIndex: tint))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    titleField
                    previewRow
                    symbolPicker
                    tintPicker
                    if let editing {
                        hideButton(for: editing)
                    }
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.vertical, TCSpacing.md)
            }
            .tcScreenBackground()
            .navigationTitle(editing == nil ? String(localized: "새 카테고리", bundle: .l10n, locale: L10n.locale) : String(localized: "카테고리 수정", bundle: .l10n, locale: L10n.locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                        .accessibilityIdentifier("customCategory.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }
                        .disabled(problem != nil)
                        .accessibilityIdentifier("customCategory.save")
                }
            }
        }
        .presentationDetents([.large])
        .onAppear(perform: load)
    }

    // MARK: - 입력

    private var titleField: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("이름")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            TextField("예: 운동", text: $title)
                .font(TCFont.body)
                .focused($titleFocused)
                .submitLabel(.done)
                .onSubmit { if problem == nil { save() } }
                .padding(TCSpacing.sm)
                .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(TCColor.surface))
                .overlay(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).stroke(TCColor.accentBorder, lineWidth: 1))
                .accessibilityIdentifier("customCategory.nameField")
                .onChange(of: title) { _, newValue in
                    // 8자를 넘게 쓰면 넘친 글자는 받지 않는다
                    if newValue.count > CustomCategory.titleLimit {
                        title = String(newValue.prefix(CustomCategory.titleLimit))
                    }
                    saveProblem = nil
                }
            HStack(alignment: .firstTextBaseline) {
                if let shown = saveProblem ?? problem, shown != .empty {
                    Text(shown.message)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.secondaryStrong)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("customCategory.error")
                } else {
                    Text("기록을 남길 때 이 카테고리를 고를 수 있어요.")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
                Spacer(minLength: TCSpacing.xs)
                Text(verbatim: "\(title.count)/\(CustomCategory.titleLimit)")
                    .font(TCFont.caption.monospacedDigit())
                    .foregroundStyle(TCColor.inkSecondary)
                    .accessibilityLabel("\(title.count)자, 최대 \(CustomCategory.titleLimit)자")
                    .accessibilityIdentifier("customCategory.count")
            }
        }
    }

    private var previewRow: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("미리보기")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            CategoryChip(item: previewItem)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("customCategory.preview")
        }
    }

    private var symbolPicker: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("아이콘")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: TCSpacing.xs), count: 6), spacing: TCSpacing.xs) {
                ForEach(CustomCategory.symbols, id: \.self) { option in
                    let selected = symbol == option
                    Button {
                        symbol = option
                    } label: {
                        Image(systemName: option)
                            .font(TCFont.headline)
                            .foregroundStyle(selected ? TCColor.accent : TCColor.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(
                                RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                                    .fill(selected ? TCColor.accentSoft : TCColor.surface)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                                    .stroke(selected ? TCColor.accent : TCColor.divider, lineWidth: selected ? 3 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(CustomCategory.symbolName(option))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("customCategory.icon.\(option)")
                }
            }
        }
    }

    private var tintPicker: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("색")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            HStack(spacing: TCSpacing.xs) {
                ForEach(0..<CustomCategory.tintCount, id: \.self) { index in
                    let selected = tint == index
                    Button {
                        tint = index
                    } label: {
                        Circle()
                            .fill(TCColor.categoryTint(index))
                            .frame(width: 30, height: 30)
                            .padding(3)
                            .overlay(Circle().stroke(selected ? TCColor.ink : Color.clear, lineWidth: 2))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(CustomCategory.tintName(index))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("customCategory.tint.\(index)")
                }
            }
        }
    }

    // MARK: - 숨기기

    private func hideButton(for category: CustomCategory) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Button(role: .destructive) {
                categoryStore.setHidden(true, id: category.id)
                dismiss()
            } label: {
                Label("이 카테고리 숨기기", systemImage: "eye.slash")
                    .font(TCFont.callout.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, TCSpacing.sm)
                    .background(RoundedRectangle(cornerRadius: TCRadius.button, style: .continuous).fill(TCColor.surfaceMuted))
            }
            .buttonStyle(.plain)
            .foregroundStyle(TCColor.secondaryStrong)
            .accessibilityIdentifier("customCategory.hide")

            Text("숨겨도 예전 기록의 이름은 그대로 남아요. 새 기록에서만 안 보여요.")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 불러오기 · 저장

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        if let category = editing.flatMap({ categoryStore.category(id: $0.id) }) ?? editing {
            title = category.title
            symbol = category.symbol
            tint = category.tintIndex
        } else {
            // 새 카테고리: 아직 안 쓴 색부터
            let used = Set(categoryStore.visibleCategories.map(\.tintIndex))
            tint = (0..<CustomCategory.tintCount).first { !used.contains($0) } ?? categoryStore.categories.count % CustomCategory.tintCount
            titleFocused = true
        }
    }

    private func save() {
        let result: Result<CustomCategory, CustomCategoryStore.CategoryProblem>
        if let editing {
            result = categoryStore.update(id: editing.id, title: title, symbol: symbol, tint: tint)
        } else {
            result = categoryStore.add(title: title, symbol: symbol, tint: tint)
        }
        switch result {
        case .success(let category):
            onSaved?(category)
            dismiss()
        case .failure(let problem):
            saveProblem = problem
        }
    }
}

#Preview {
    Text("미리보기")
        .sheet(isPresented: .constant(true)) {
            CustomCategoryEditorSheet(mode: .add)
                .environment(CustomCategoryStore.shared)
        }
}
