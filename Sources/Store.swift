import Foundation
import Combine
import AppKit

/// 全部状态 + 本地持久化。只依赖 UserDefaults，没有任何网络代码。
@MainActor
final class AppStore: ObservableObject {

    private let ud = UserDefaults.standard
    private enum Key {
        static let modules = "modules"
        // 旧版本遗留，仅用于一次性迁移
        static let legacyBirth = "birthDate"
        static let legacyTarget = "targetAge"
        static let legacyMeEmoji = "meEmoji"
        static let legacyEvents = "events"
    }

    /// 旧版的一个倒计时条目，只在迁移时用
    private struct LegacyEvent: Decodable {
        var id: UUID
        var title: String
        var emoji: String
        var date: Date
        var createdAt: Date
    }

    // MARK: - 数据

    @Published var modules: [Module] = [] {
        didSet {
            saveModules()
            refreshIcon()
        }
    }

    // MARK: - 运行时状态

    @Published private(set) var now: Date = Date()
    /// 菜单栏图标：固定是人生进度环。只在启动和模块变化时重画，不随定时器刷新。
    @Published private(set) var iconImage: NSImage = MenuBarIcon.make(progress: 0)
    @Published private(set) var launchAtLogin: Bool = false

    /// 当前打开的详情页模块 id
    @Published var detailID: UUID?

    /// 正在新增 / 编辑的草稿；非 nil 时面板显示配置页
    @Published var draft: ModuleDraft?

    private var timer: Timer?
    private var fastTimer: Timer?

    /// 每次取值都读系统的当前日历：时区 / 历法设置变了不用重启应用
    var cal: Calendar { Calendar.current }

    // MARK: - 初始化

    init() {
        let loaded: [Module]
        if let data = ud.data(forKey: Key.modules),
           let decoded = try? JSONDecoder().decode([Module].self, from: data) {
            loaded = Self.dedupe(decoded)
        } else {
            loaded = Self.migrate(from: ud)
        }
        modules = loaded
        saveModules()          // init 内的赋值不触发 didSet，这里手动落盘

        launchAtLogin = LoginItem.isEnabled
        refreshIcon()
        startTimer()
    }

    /// 一次性清掉历史遗留的重复模块：纪念日/倒计时保留全部，其余三类各保留最早的一份。
    private static func dedupe(_ list: [Module]) -> [Module] {
        var seen = Set<ModuleKind>()
        var out: [Module] = []
        for m in list {
            if m.kind.allowsMultiple || !seen.contains(m.kind) {
                seen.insert(m.kind)
                out.append(m)
            }
        }
        return out
    }

    deinit {
        timer?.invalidate()
        fastTimer?.invalidate()
    }

    /// 把旧版（固定四块布局）的数据转成模块
    private static func migrate(from ud: UserDefaults) -> [Module] {
        let cal = Calendar.current
        let birth: Date
        if ud.object(forKey: Key.legacyBirth) == nil {
            // 没有旧数据时的占位值：25 年前的今天
            birth = cal.date(byAdding: .year, value: -25, to: cal.startOfDay(for: Date())) ?? Date()
        } else {
            birth = Date(timeIntervalSince1970: ud.double(forKey: Key.legacyBirth))
        }
        let savedTarget = ud.integer(forKey: Key.legacyTarget)
        let target = savedTarget > 0 ? savedTarget : 75
        let meEmoji = ud.string(forKey: Key.legacyMeEmoji) ?? "🐣"

        var life = Module(kind: .life, title: "人生进度")
        life.date = birth
        life.targetAge = target

        var age = Module(kind: .age, title: "我")
        age.date = birth
        age.emoji = meEmoji

        var list: [Module] = [life, age]

        if let data = ud.data(forKey: Key.legacyEvents),
           let events = try? JSONDecoder().decode([LegacyEvent].self, from: data) {
            for e in events.sorted(by: { $0.createdAt < $1.createdAt }) {
                var m = Module(kind: .countdown, title: e.title)
                m.id = e.id
                m.emoji = e.emoji
                m.date = e.date
                list.append(m)
            }
        }
        return list
    }

    private func saveModules() {
        guard let data = try? JSONEncoder().encode(modules) else { return }
        ud.set(data, forKey: Key.modules)
    }

    // MARK: - 定时刷新
    // 面板关着时 30 秒一次纯日期计算；只有详情页打开时才提到 30 次/秒。

    private func startTimer() {
        let t = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        now = Date()
    }

    private func startFastTick() {
        stopFastTick()
        now = Date()
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.now = Date()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        fastTimer = t
    }

    private func stopFastTick() {
        fastTimer?.invalidate()
        fastTimer = nil
    }

    /// 菜单栏图标固定画「人生进度」环。没有人生进度模块时画空环。
    private func refreshIcon() {
        let p = modules.first { $0.kind == .life }.map { lifeProgress($0) } ?? 0
        iconImage = MenuBarIcon.make(progress: p)
    }

    // MARK: - 模块增删改

    func module(_ id: UUID?) -> Module? {
        guard let id else { return nil }
        return modules.first { $0.id == id }
    }

    /// 这类模块现在还能不能再加（纪念日不限，其余三类各只能有一份）
    func canAdd(_ kind: ModuleKind) -> Bool {
        kind.allowsMultiple || !modules.contains { $0.kind == kind }
    }

    func beginNew(_ kind: ModuleKind) {
        guard canAdd(kind) else { return }
        draft = ModuleDraft(kind: kind, existing: nil)
    }

    func beginEdit(_ m: Module) {
        draft = ModuleDraft(kind: m.kind, existing: m)
    }

    /// 保存草稿。返回保存后的模块 id（新增时用来决定是否跳到详情页）
    @discardableResult
    func commit() -> UUID? {
        guard let draft, draft.canSave else { return nil }
        var m = draft.build()
        m.date = cal.startOfDay(for: m.date)   // 只按天算，抹掉时分秒
        if let idx = modules.firstIndex(where: { $0.id == m.id }) {
            modules[idx] = m
        } else {
            modules.append(m)
        }
        self.draft = nil
        return m.id
    }

    func cancelDraft() {
        draft = nil
    }

    func delete(_ m: Module) {
        modules.removeAll { $0.id == m.id }
        if detailID == m.id { detailID = nil }
    }

    /// 直接开关时间进度里的某个维度，立即生效
    func setTile(_ k: TileKind, _ on: Bool, for m: Module) {
        guard let idx = modules.firstIndex(where: { $0.id == m.id }) else { return }
        var updated = modules[idx]
        k.set(on, on: &updated)
        modules[idx] = updated
    }

    // MARK: - 详情页

    func openDetail(_ m: Module) {
        detailID = m.id
        startFastTick()
    }

    func closeDetail() {
        detailID = nil
        stopFastTick()
    }

    // MARK: - 数值

    func daysLived(_ m: Module) -> Int {
        max(0, LifeMetrics.dayDiff(m.date, now, cal: cal))
    }

    func exactAge(_ m: Module) -> Double {
        LifeMetrics.exactAge(birth: m.date, now: now, cal: cal)
    }

    func preciseAge(_ m: Module) -> Double {
        LifeMetrics.preciseAge(birth: m.date, now: now)
    }

    func lifeProgress(_ m: Module) -> Double {
        min(1, max(0, exactAge(m) / Double(max(1, m.targetAge))))
    }

    func preciseLifeProgress(_ m: Module) -> Double {
        min(1, max(0, preciseAge(m) / Double(max(1, m.targetAge))))
    }

    /// 倒计时：>0 未来，<0 过去（按整天）
    func countdownDiff(_ m: Module) -> Int {
        LifeMetrics.dayDiff(now, m.date, cal: cal)
    }

    /// 倒计时：精确到秒的剩余 / 已过天数（负数表示已过）
    func preciseCountdownDays(_ m: Module) -> Double {
        m.date.timeIntervalSince(now) / 86400.0
    }

    var timeProgress: TimeProgress { TimeProgress.current(now: now, cal: cal) }

    // MARK: - 后台常驻 / 开机自启

    /// 失败时开关不会翻上去（状态直接读 plist 是否存在），不需要额外报错通道
    func setLaunchAtLogin(_ on: Bool) {
        if on {
            try? LoginItem.enable()
        } else {
            LoginItem.disable()
        }
        launchAtLogin = LoginItem.isEnabled
    }
}
