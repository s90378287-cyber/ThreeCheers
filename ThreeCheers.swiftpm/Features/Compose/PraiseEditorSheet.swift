import SwiftUI

/// 텍스트로 칭찬을 작성하는 시트.
struct PraiseEditorSheet: View {
    @Environment(PraiseStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var content = ""
    @State private var category: PraiseCategory?
    @FocusState private var isEditorFocused: Bool

    private var trimmedContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool { !trimmedContent.isEmpty }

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
            .navigationTitle("오늘의 뿌듯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("뿌듯 저장하기", action: save)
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
        .interactiveDismissDisabled(!trimmedContent.isEmpty)
    }

    // MARK: - 하위 뷰

    private var editor: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("오늘 어떤 순간이 나를 뿌듯하게 했나요?")
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)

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
        if store.add(content: trimmedContent, category: category, source: .text) {
            dismiss()
        }
    }
}

#Preview {
    Text("미리보기")
        .sheet(isPresented: .constant(true)) {
            PraiseEditorSheet()
                .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        }
}
