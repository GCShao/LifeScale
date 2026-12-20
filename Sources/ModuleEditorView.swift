import SwiftUI

// MARK: - 配置页：新增 / 编辑模块

struct ModuleEditorView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject var draft: ModuleDraft

    private var isEditing: Bool { draft.existingID != nil }

    private var nameLabel: String {
        switch draft.kind {
        case .countdown: return "事件名称"
        case .age: return "谁的年龄"
        case .life, .timeProgress: return "标题"
        }
    }

    private var dateLabel: String {
        draft.kind == .countdown ? "日期" : "出生日期"
    }

    private var presets: [String] {
        draft.kind == .age ? ["🐣", "🥰", "🧑", "👶"] : ["🥳", "💍", "📅", "⏳"]
    }

    var body: some View {
        VStack(spacing: 0) {
            PageBar(title: isEditing ? "编辑" : "新建",
                    onBack: { store.cancelDraft() },
                    onSave: draft.canSave ? { save() } : nil)
            Divider()

            VStack(spacing: 0) {
                if draft.kind != .timeProgress {
                    pickerArea
                        .padding(.horizontal, 16)
                        .padding(.top, 18)
                        .padding(.bottom, 16)
                }

                nameArea
                    .padding(.horizontal, 16)
                    .padding(.top, draft.kind == .timeProgress ? 18 : 0)
                    .padding(.bottom, 14)

                Divider()

                if draft.kind == .timeProgress {
                    ForEach(TileKind.allCases, id: \.self) { k in
                        tileRow(k)
                        Divider().padding(.leading, 16)
                    }
                } else {
                    FieldRow(label: dateLabel) {
                        DatePicker("", selection: $draft.date, displayedComponents: .date)
                            .datePickerStyle(.field)
                            .labelsHidden()
                    }
                    Divider().padding(.leading, 16)
                }

                if draft.kind == .life {
                    FieldRow(label: "预计寿命") {
                        Stepper(value: $draft.targetAge, in: 1...150) {
                            Text(verbatim: "\(draft.targetAge) 岁")
                                .monospacedDigit()
                        }
                        .fixedSize()
                    }
                }
            }
        }
    }

    // MARK: 图标 / 颜色

    @ViewBuilder
    private var pickerArea: some View {
        switch draft.kind {
        case .life:
            HStack(spacing: 14) {
                RingProgress(progress: 0.36, size: 46, lineWidth: 5,
                             tint: Palette.color(draft.tintIndex))
                SwatchRow(selection: $draft.tintIndex)
            }
        default:
            HStack(spacing: 10) {
                Text(draft.emoji)
                    .font(.system(size: 24))
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.primary.opacity(0.08)))
                TextField("", text: $draft.emoji)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 46)
                ForEach(presets, id: \.self) { item in
                    Button {
                        draft.emoji = item
                    } label: {
                        Text(item)
                            .font(.system(size: 18))
                            .padding(3)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(draft.emoji == item ? Color.accentColor.opacity(0.25)
                                                              : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: 名称

    private var nameArea: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(nameLabel)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            TextField("请输入……", text: $draft.title)
                .textFieldStyle(.plain)
                .font(.system(size: 22))
        }
    }

    // MARK: 时间进度子项

    private func tileRow(_ k: TileKind) -> some View {
        let on = Binding(
            get: { draft.isOn(k) },
            set: { draft.setTile(k, $0) }
        )
        return HStack(spacing: 12) {
            Toggle("", isOn: on)
                .labelsHidden()
                .toggleStyle(.checkbox)
            RingProgress(progress: 0.4, size: 20, lineWidth: 3, tint: k.tint)
            Text(k.label)
                .font(.system(size: 13))
            Spacer(minLength: 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: 保存

    private func save() {
        let wasNew = draft.existingID == nil
        guard let id = store.commit() else { return }
        // 新建的直接进详情页，方便看效果
        if wasNew {
            store.openDetail(store.module(id)!)
        }
    }
}
