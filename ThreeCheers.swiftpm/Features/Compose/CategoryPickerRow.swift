import SwiftUI

/// 기록 작성(글·음성) 시트의 카테고리 칩 줄.
///
/// 기본 6종 → 보이는 나만의 카테고리 → 끝에 '＋ 새 카테고리' 칩. 하나만 고를 수 있고, 고른 칩을 다시 누르면 해제된다.
/// 고친 기록이 숨긴 나만의 카테고리로 되어 있으면 그 칩도 (선택된 채로) 보여 준다.
/// 식별자: 기본 `<prefix>.category.<rawValue>` (UI 테스트가 쓴다 — 바꾸지 않는다),
///        나만의 `<prefix>.category.custom.<id>`, 새 카테고리 `<prefix>.category.add`.
struct CategoryPickerRow: View {
    /// 선택 값 (`PraiseCategoryItem.id`: 기본 rawValue 또는 "c-xxxxxxxx"), 없으면 nil
    @Binding var selectionID: String?
    /// "editor" 또는 "voice"
    let identifierPrefix: String

    @Environment(CustomCategoryStore.self) private var categoryStore
    @State private var showingNewCategory = false

    private var items: [PraiseCategoryItem] {
        var items = PraiseCategoryItem.pickerItems(store: categoryStore)
        // 숨긴 나만의 카테고리로 남긴 기록을 고칠 때도 지금 값이 보이게
        if let selectionID, !items.contains(where: { $0.id == selectionID }),
           let current = PraiseCategoryItem.resolve(selectionID: selectionID, store: categoryStore) {
            items.append(current)
        }
        return items
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack {
                Text("카테고리")
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Text("선택")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: TCSpacing.xs) {
                        ForEach(items) { item in
                            chip(for: item)
                                .id(item.id)
                        }
                        addChip
                    }
                    .padding(.vertical, TCSpacing.xxs)
                }
                .onChange(of: selectionID) { _, newValue in
                    // 새로 만든 카테고리를 고르면 그 칩이 보이게 옮긴다
                    guard let newValue, PraiseCategory(rawValue: newValue) == nil else { return }
                    withAnimation { proxy.scrollTo(newValue, anchor: .center) }
                }
            }
        }
        .sheet(isPresented: $showingNewCategory) {
            CustomCategoryEditorSheet(mode: .add) { created in
                selectionID = created.id
            }
        }
    }

    private func chip(for item: PraiseCategoryItem) -> some View {
        let selected = selectionID == item.id
        return Button {
            selectionID = selected ? nil : item.id
        } label: {
            CategoryChip(item: item, isSelected: selected)
        }
        .buttonStyle(TCPressableStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(item.customCategoryID.map { "\(identifierPrefix).category.custom.\($0)" }
                                 ?? "\(identifierPrefix).category.\(item.id)")
    }

    private var addChip: some View {
        Button {
            showingNewCategory = true
        } label: {
            Label("새 카테고리", systemImage: "plus")
                .font(TCFont.caption.weight(.semibold))
                .foregroundStyle(TCColor.accent)
                .padding(.horizontal, TCSpacing.xs)
                .padding(.vertical, TCSpacing.xxs)
                .overlay(Capsule().strokeBorder(TCColor.accentBorder, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
        }
        .buttonStyle(TCPressableStyle())
        .accessibilityIdentifier("\(identifierPrefix).category.add")
    }
}
