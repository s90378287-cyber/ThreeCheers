import SwiftUI

/// 설정 > 나만의 카테고리.
///
/// 기본 카테고리 6종(읽기 전용) · 나만의 카테고리(만들기 · 고치기 · 숨기기) · 숨긴 카테고리(다시 보이기).
/// 지우는 대신 숨긴다 — 예전 기록의 이름·아이콘·색을 지키기 위해서다.
struct CustomCategoryManageView: View {
    @Environment(CustomCategoryStore.self) private var categoryStore

    @State private var editing: CustomCategoryEditorSheet.Mode?
    @State private var notice: String?

    var body: some View {
        List {
            Section("기본 카테고리") {
                ForEach(PraiseCategory.allCases) { category in
                    builtInRow(category)
                }
            }

            Section {
                ForEach(categoryStore.visibleCategories) { category in
                    row(for: category)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button("숨기기") { hide(category) }
                                .tint(TCColor.inkSecondary)
                        }
                }

                Button {
                    editing = .add
                } label: {
                    Label("새 카테고리", systemImage: "plus.circle")
                        .foregroundStyle(TCColor.accent)
                }
                .accessibilityIdentifier("customCategory.add")
            } header: {
                Text("나만의 카테고리 \(categoryStore.visibleCategories.count)개")
            } footer: {
                Text("지우거나 숨겨도 예전 기록의 이름은 그대로 남아요. 이름은 \(CustomCategory.titleLimit)자까지, 같은 이름은 하나만 만들 수 있어요.")
            }

            if !categoryStore.hiddenCategories.isEmpty {
                Section("숨긴 카테고리") {
                    ForEach(categoryStore.hiddenCategories) { category in
                        HStack(spacing: TCSpacing.sm) {
                            Image(systemName: category.symbol)
                                .foregroundStyle(TCColor.inkSecondary)
                                .frame(width: 24)
                            Text(verbatim: category.title)
                                .foregroundStyle(TCColor.inkSecondary)
                            Spacer()
                            Button("다시 보이기") { show(category) }
                                .font(TCFont.callout.weight(.semibold))
                                .foregroundStyle(TCColor.accent)
                                .buttonStyle(.borderless)
                                .accessibilityIdentifier("customCategory.show.\(category.id)")
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("customCategory.hidden.\(category.id)")
                    }
                }
            }

            if let notice {
                Section {
                    Text(notice)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.secondaryStrong)
                        .accessibilityIdentifier("customCategory.notice")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .tcScreenBackground()
        .navigationTitle("나만의 카테고리")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { mode in
            CustomCategoryEditorSheet(mode: mode)
        }
    }

    private func builtInRow(_ category: PraiseCategory) -> some View {
        HStack(spacing: TCSpacing.sm) {
            Circle()
                .fill(TCColor.category(category))
                .frame(width: 10, height: 10)
            Image(systemName: category.systemImage)
                .foregroundStyle(TCColor.ink)
                .frame(width: 24)
            Text(verbatim: category.label)
                .foregroundStyle(TCColor.ink)
            Spacer()
            Text("기본")
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
                .padding(.horizontal, TCSpacing.xs)
                .padding(.vertical, 2)
                .background(Capsule().fill(TCColor.surfaceMuted))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("customCategory.builtIn.\(category.rawValue)")
    }

    private func row(for category: CustomCategory) -> some View {
        Button {
            editing = .edit(category)
        } label: {
            HStack(spacing: TCSpacing.sm) {
                Image(systemName: category.symbol)
                    .font(TCFont.callout.weight(.semibold))
                    .foregroundStyle(TCColor.ink)
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: TCRadius.chip / 1.5, style: .continuous)
                            .fill(TCColor.categoryTint(category.tintIndex).opacity(0.45))
                    )
                Text(verbatim: category.title)
                    .foregroundStyle(TCColor.ink)
                Spacer(minLength: TCSpacing.xs)
                Text("수정")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.accent)
                Image(systemName: "chevron.right")
                    .font(TCFont.micro.weight(.semibold))
                    .foregroundStyle(TCColor.inkDisabled)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(category.title + String(localized: ", 나만의 카테고리", bundle: .l10n, locale: L10n.locale))
        .accessibilityHint("눌러서 고쳐요")
        .accessibilityIdentifier("customCategory.row.\(category.id)")
    }

    private func hide(_ category: CustomCategory) {
        notice = categoryStore.setHidden(true, id: category.id)?.message
    }

    private func show(_ category: CustomCategory) {
        notice = categoryStore.setHidden(false, id: category.id)?.message
    }
}

#Preview {
    NavigationStack {
        CustomCategoryManageView()
    }
    .environment(CustomCategoryStore.shared)
}
