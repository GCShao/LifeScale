import SwiftUI

/// 删除确认开关（不能用 @State，本机缺 SwiftUI 宏插件）
final class ConfirmFlag: ObservableObject {
    @Published var show = false
}

// MARK: - 详情页：点任意模块进去，看到实时跳动的数字

struct ModuleDetailView: View {
    @EnvironmentObject private var store: AppStore
    let module: Module
    @StateObject private var confirm = ConfirmFlag()

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Divider()

            if confirm.show {
                deleteBar
                Divider()
            }

            if module.kind == .timeProgress {
                timeBody
            } else {
                singleBody
            }
        }
    }

    // MARK: 顶栏

    private var topBar: some View {
        HStack {
            Button {
                store.closeDetail()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28, alignment: .leading)
            }
            .buttonStyle(.plain)

            Spacer()
            Text("详情")
                .font(.system(size: 15, weight: .semibold))
            Spacer()

            HStack(spacing: 10) {
                Button {
                    confirm.show.toggle()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundStyle(confirm.show ? Color.red : Color.secondary)
                }
                .buttonStyle(.plain)

                Button {
                    store.beginEdit(module)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .frame(width: 28, height: 28, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: 删除确认（页内，不用系统弹窗 —— 菜单栏窗口弹不出 alert）

    private var deleteBar: some View {
        HStack(spacing: 10) {
            Text("删除「\(module.title)」")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button("取消") { confirm.show = false }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Button("删除") {
                store.delete(module)
                store.closeDetail()
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.red)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(Color.red.opacity(0.08))
    }

    // MARK: 单值模块

    private var singleBody: some View {
        VStack(spacing: 0) {
            emblem
                .padding(.top, 28)

            Text(module.title)
                .font(.system(size: 19, weight: .medium))
                .padding(.top, 20)

            Text(verbatim: subtitle)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 6)

            numberBox(live, unit: liveUnit)
                .padding(.top, 22)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 26)
    }

    @ViewBuilder
    private var emblem: some View {
        switch module.kind {
        case .life:
            RingProgress(progress: store.preciseLifeProgress(module),
                         size: 108, lineWidth: 11,
                         tint: Palette.color(module.tintIndex))
        default:
            Text(module.emoji)
                .font(.system(size: 62))
                .frame(height: 108)
        }
    }

    // MARK: 时间进度模块：五个维度各带一个开关，拨一下立即生效

    private var timeBody: some View {
        let tp = store.timeProgress
        return VStack(spacing: 0) {
            ForEach(Array(TileKind.allCases.enumerated()), id: \.element) { idx, k in
                if idx > 0 { Divider().padding(.leading, 16) }
                tileRow(k, tp: tp)
            }
        }
    }

    private func tileRow(_ k: TileKind, tp: TimeProgress) -> some View {
        let on = k.isOn(module)
        let binding = Binding(
            get: { k.isOn(module) },
            set: { store.setTile(k, $0, for: module) }
        )
        return HStack(spacing: 14) {
            RingProgress(progress: tp.progress(k), size: 40, lineWidth: 4, tint: k.tint)
                .opacity(on ? 1 : 0.3)

            VStack(alignment: .leading, spacing: 2) {
                Text(k.label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(on ? Color.primary : Color.secondary)
                    .lineLimit(1)
                    .fixedSize()
                Text(tp.note(k))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            Spacer(minLength: 8)

            if on {
                Text(verbatim: Fmt.fixed(tp.progress(k) * 100, 6) + "%")
                    .font(.system(size: 15, weight: .light))
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }

            Toggle("", isOn: binding)
                .labelsHidden()
                .toggleStyle(.switch)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: 文案

    private var subtitle: String {
        switch module.kind {
        case .life:
            return "一生 · \(Fmt.ageString(store.exactAge(module)))岁/\(module.targetAge)岁 · 已过去"
        case .age:
            return "\(Fmt.dateString(module.date)) · \(store.daysLived(module))天"
        case .countdown:
            let d = store.countdownDiff(module)
            let dateText = Fmt.dateString(module.date)
            if d == 0 { return "\(dateText) · 就是今天" }
            return d > 0 ? "\(dateText) · 还有" : "\(dateText) · 已过"
        case .timeProgress:
            return ""
        }
    }

    private var live: String {
        switch module.kind {
        case .life:
            return Fmt.fixed(store.preciseLifeProgress(module) * 100, 9)
        case .age:
            return Fmt.fixed(store.preciseAge(module), 9)
        case .countdown:
            return Fmt.fixed(abs(store.preciseCountdownDays(module)), 9)
        case .timeProgress:
            return ""
        }
    }

    private var liveUnit: String {
        module.kind == .life ? "%" : (module.kind == .age ? "岁" : "天")
    }

    private func numberBox(_ value: String, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(verbatim: value)
                .font(.system(size: 30, weight: .light))
                .monospacedDigit()
            Text(unit)
                .font(.system(size: 19, weight: .light))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(0.07))
        )
    }
}
