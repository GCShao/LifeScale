import SwiftUI
import AppKit

// MARK: - 菜单栏面板

/// 面板内容高度。菜单栏弹窗按内容自适应，ScrollView 必须拿到确定高度，
/// 所以先给一个估计值，再用量到的真实内容高度替换。
final class PanelMetrics: ObservableObject {
    private static let maxScroll: CGFloat = 460
    @Published private(set) var scrollHeight: CGFloat = 300

    func accept(_ measured: CGFloat) {
        guard measured > 1 else { return }          // 忽略塌缩时的 0
        let target = min(measured, Self.maxScroll)
        guard abs(target - scrollHeight) > 0.5 else { return }
        scrollHeight = target
    }
}

struct PopoverView: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var metrics = PanelMetrics()

    var body: some View {
        VStack(spacing: 0) {
            if let draft = store.draft {
                ModuleEditorView(draft: draft)
            } else if let m = store.module(store.detailID) {
                ModuleDetailView(module: m)
            } else {
                header
                Divider()
                ScrollView {
                    PopoverContent()
                        .padding(.vertical, 2)
                        .background(
                            GeometryReader { geo in
                                Color.clear
                                    .onAppear { metrics.accept(geo.size.height) }
                                    .onChange(of: geo.size.height) { _, h in metrics.accept(h) }
                            }
                        )
                }
                // 关键：弹窗按内容自适应，ScrollView 必须给确定高度，否则塌成 0
                .frame(height: metrics.scrollHeight)
            }
        }
        .frame(width: 340)
    }

    // MARK: 顶栏

    private var header: some View {
        HStack {
            Menu {
                Toggle("随系统启动", isOn: Binding(
                    get: { store.launchAtLogin },
                    set: { store.setLaunchAtLogin($0) }
                ))
                Divider()
                Button("退出应用") {
                    NSApplication.shared.terminate(nil)
                }
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

            Spacer()
            Text("人生刻度")
                .font(.system(size: 15, weight: .semibold))
            Spacer()

            Menu {
                ForEach(ModuleKind.allCases, id: \.self) { kind in
                    Button(kind.menuTitle) { store.beginNew(kind) }
                        .disabled(!store.canAdd(kind))
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .light))
                    .foregroundStyle(.secondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}

// MARK: - 面板内容

struct PopoverContent: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(spacing: 0) {
            if store.modules.isEmpty {
                Text("点右上角 + 添加模块")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 28)
            } else {
                ForEach(Array(store.modules.enumerated()), id: \.element.id) { idx, m in
                    if idx > 0 { rowDivider }
                    ModuleRow(module: m)
                }
            }
        }
    }

    private var rowDivider: some View {
        Divider().padding(.leading, 16)
    }
}

// MARK: - 单个模块

struct ModuleRow: View {
    @EnvironmentObject private var store: AppStore
    let module: Module

    var body: some View {
        switch module.kind {
        case .timeProgress:
            timeSection
        case .life:
            row(leading: .ring) {
                BigValue(value: Fmt.percentString(store.lifeProgress(module)), unit: "%")
            }
        case .age:
            row(leading: .emoji) {
                BigValue(value: Fmt.ageString(store.exactAge(module)), unit: "岁")
            }
        case .countdown:
            row(leading: .emoji) {
                let d = store.countdownDiff(module)
                BigValue(value: String(abs(d)), unit: "天")
            }
        }
    }

    private enum Leading { case ring, emoji }

    private func row<L: View>(leading: Leading, @ViewBuilder trailing: () -> L) -> some View {
        Button {
            store.openDetail(module)
        } label: {
            HStack(spacing: 12) {
                switch leading {
                case .ring:
                    RingProgress(progress: store.lifeProgress(module),
                                 tint: Palette.color(module.tintIndex))
                case .emoji:
                    Text(module.emoji)
                        .font(.system(size: 25))
                        .frame(width: 34, height: 34)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(module.title)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                    Text(verbatim: subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 8)
                trailing()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(RowButtonStyle())
    }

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

    // 时间进度：整块可点进详情，里面按开关显示对应维度
    private var timeSection: some View {
        let tp = store.timeProgress
        let on = TileKind.allCases.filter { $0.isOn(module) }
        return Button {
            store.openDetail(module)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                Text(module.title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)

                if on.isEmpty {
                    Text("未勾选任何进度")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                } else {
                    HStack(spacing: 0) {
                        ForEach(on, id: \.self) { k in
                            TimeTile(kind: k, progress: tp.progress(k), note: tp.note(k))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
    }
}

// MARK: - 时间进度小方块

struct TimeTile: View {
    let kind: TileKind
    let progress: Double
    let note: String

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RingProgress(progress: progress, size: 32, lineWidth: 3.5, tint: kind.tint)
                Text(verbatim: String(Fmt.percent(progress)))
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
            }
            Text(kind.short)
                .font(.system(size: 11, weight: .medium))
            Text(note)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
