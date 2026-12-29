import SwiftUI

/// 설정 > 빠른 뿌듯 칩 관리.
///
/// 보이는 칩·숨긴 칩을 한눈에 보고, 새 칩 만들기 · 고치기(문구·아이콘·색) · 숨기기 · 지우기 · 순서 바꾸기 ·
/// '기본 칩 복원'을 할 수 있다. 보이는 칩은 늘 1개 이상 남긴다.
struct QuickChipManageView: View {
    @Environment(QuickChipStore.self) private var chipStore

    @State private var editing: QuickChipEditorSheet.Mode?
    @State private var confirmRestore = false
    @State private var notice: String?

    var body: some View {
        List {
            Section {
                ForEach(chipStore.visibleChips) { chip in
                    row(for: chip)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if chip.isBuiltIn {
                                Button("숨기기") { hide(chip) }
                                    .tint(TCColor.inkSecondary)
                            } else {
                                Button("삭제", role: .destructive) { remove(chip) }
                            }
                        }
                }
                .onMove(perform: moveVisible)

                Button {
                    editing = .add
                } label: {
                    Label("새 칩 만들기", systemImage: "plus.circle")
                        .foregroundStyle(TCColor.accent)
                }
                .accessibilityIdentifier("settings.chips.add")
            } header: {
                Text("보이는 칩 \(chipStore.visibleChips.count)개")
            } footer: {
                Text("칩을 누르면 문구·아이콘·색을 고칠 수 있어요. 왼쪽으로 밀면 숨기기(기본 칩)·삭제(내가 만든 칩). 문구는 공백 포함 \(QuickPraiseChip.titleLimit)자까지, 같은 문구는 하나만 만들 수 있어요.")
            }

            if !chipStore.hiddenChips.isEmpty {
                Section("숨긴 칩") {
                    ForEach(chipStore.hiddenChips) { chip in
                        HStack {
                            Image(systemName: chip.systemImage)
                                .foregroundStyle(TCColor.inkSecondary)
                                .frame(width: 24)
                            Text(chip.title)
                                .foregroundStyle(TCColor.inkSecondary)
                            Spacer()
                            Button("다시 보이기") {
                                chipStore.setHidden(false, id: chip.id)
                            }
                            .font(TCFont.callout.weight(.semibold))
                            .foregroundStyle(TCColor.accent)
                            .buttonStyle(.borderless)
                            .accessibilityIdentifier("settings.chips.show.\(chip.id)")
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("settings.chips.hidden.\(chip.id)")
                    }
                }
            }

            Section {
                Button {
                    confirmRestore = true
                } label: {
                    Label("기본 칩 복원", systemImage: "arrow.counterclockwise")
                        .foregroundStyle(TCColor.accent)
                }
                .accessibilityIdentifier("settings.chips.restore")
            } footer: {
                Text("기본 칩 8개를 처음 문구로 되돌리고 모두 다시 보이게 해요. 내가 만든 칩은 그대로 남아요.")
            }

            if let notice {
                Section {
                    Text(notice)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.secondaryStrong)
                        .accessibilityIdentifier("settings.chips.notice")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .tcScreenBackground()
        .navigationTitle("빠른 뿌듯 칩 관리")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            EditButton()
        }
        .sheet(item: $editing) { mode in
            QuickChipEditorSheet(mode: mode)
        }
        .confirmationDialog("기본 칩을 복원할까요?", isPresented: $confirmRestore, titleVisibility: .visible) {
            Button("기본 칩 복원") {
                chipStore.restoreDefaults()
                notice = nil
            }
            .accessibilityIdentifier("settings.chips.restore.confirm")
            Button("취소", role: .cancel) {}
        } message: {
            Text("기본 칩 8개를 처음 문구로 되돌리고 모두 보이게 해요.")
        }
    }

    private func row(for chip: QuickPraiseChip) -> some View {
        Button {
            editing = .edit(chip)
        } label: {
            HStack(spacing: TCSpacing.sm) {
                QuickChipCapsule(chip: chip)
                    .frame(maxWidth: 190, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: TCSpacing.xs)
                Text(chip.isBuiltIn ? String(localized: "기본", bundle: .l10n, locale: L10n.locale) : String(localized: "내 칩", bundle: .l10n, locale: L10n.locale))
                    .font(TCFont.micro)
                    .foregroundStyle(chip.isBuiltIn ? TCColor.inkSecondary : TCColor.accent)
                    .padding(.horizontal, TCSpacing.xs)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(chip.isBuiltIn ? TCColor.surfaceMuted : TCColor.accentSoft))
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(TCColor.inkDisabled)
            }
            // 칩과 '기본' 표시 사이 빈 곳을 눌러도 열리게 한다 (.plain 버튼은 빈 곳을 누를 수 없음)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(chip.title + (chip.isBuiltIn ? String(localized: ", 기본 칩", bundle: .l10n, locale: L10n.locale) : String(localized: ", 내가 만든 칩", bundle: .l10n, locale: L10n.locale)))
        .accessibilityHint("눌러서 고쳐요")
        .accessibilityIdentifier("settings.chips.row.\(chip.id)")
    }

    private func hide(_ chip: QuickPraiseChip) {
        notice = chipStore.setHidden(true, id: chip.id) ? nil : String(localized: "빠른 칩은 하나 이상 남겨 둬야 해요.", bundle: .l10n, locale: L10n.locale)
    }

    private func remove(_ chip: QuickPraiseChip) {
        notice = chipStore.delete(id: chip.id) ? nil : String(localized: "빠른 칩은 하나 이상 남겨 둬야 해요.", bundle: .l10n, locale: L10n.locale)
    }

    /// 보이는 칩 목록 안에서 옮긴 것을 전체 목록 위치로 바꿔 저장한다.
    private func moveVisible(from source: IndexSet, to destination: Int) {
        let visible = chipStore.visibleChips
        let all = chipStore.chips
        func fullIndex(_ visibleIndex: Int) -> Int {
            if visibleIndex >= visible.count { return all.count }
            return all.firstIndex(where: { $0.id == visible[visibleIndex].id }) ?? all.count
        }
        let fullSource = IndexSet(source.map(fullIndex))
        chipStore.move(fromOffsets: fullSource, toOffset: fullIndex(destination))
    }
}

#Preview {
    NavigationStack {
        QuickChipManageView()
    }
    .environment(QuickChipStore.shared)
}
