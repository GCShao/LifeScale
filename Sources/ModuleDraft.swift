import Foundation
import Combine
import AppKit

/// 新增 / 编辑模块时的草稿。
/// 用 ObservableObject 而不是 @State：本机 Command Line Tools 缺 SwiftUI 宏插件，@State 无法展开。
final class ModuleDraft: ObservableObject {
    let existingID: UUID?
    let kind: ModuleKind

    @Published var title: String
    @Published var emoji: String
    @Published var tintIndex: Int
    @Published var date: Date
    @Published var targetAge: Int
    @Published var showYear: Bool
    @Published var showQuarter: Bool
    @Published var showMonth: Bool
    @Published var showWeek: Bool
    @Published var showDay: Bool

    /// 名称为空的模块（倒计时、年龄）不允许保存
    var canSave: Bool {
        switch kind {
        case .countdown, .age:
            return !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .life, .timeProgress:
            return true
        }
    }

    init(kind: ModuleKind, existing: Module?) {
        self.kind = kind
        existingID = existing?.id

        let cal = Calendar.current
        // 新建模块时的占位出生日期：25 年前的今天，不含任何真实个人信息
        let defaultBirth = cal.date(byAdding: .year, value: -25, to: cal.startOfDay(for: Date())) ?? Date()

        switch kind {
        case .countdown:
            title = existing?.title ?? ""
            emoji = existing?.emoji ?? "⏳"
            date = existing?.date ?? cal.startOfDay(for: Date())
        case .life:
            title = existing?.title ?? "人生进度"
            emoji = existing?.emoji ?? "⏳"
            date = existing?.date ?? defaultBirth
        case .age:
            title = existing?.title ?? ""
            emoji = existing?.emoji ?? "🐣"
            date = existing?.date ?? defaultBirth
        case .timeProgress:
            title = existing?.title ?? "时间进度"
            emoji = existing?.emoji ?? "⏳"
            date = existing?.date ?? cal.startOfDay(for: Date())
        }

        tintIndex = existing?.tintIndex ?? 0
        targetAge = existing?.targetAge ?? 75
        showYear = existing?.showYear ?? true
        showQuarter = existing?.showQuarter ?? false
        showMonth = existing?.showMonth ?? true
        showWeek = existing?.showWeek ?? true
        showDay = existing?.showDay ?? true
    }

    func isOn(_ k: TileKind) -> Bool {
        switch k {
        case .year: return showYear
        case .quarter: return showQuarter
        case .month: return showMonth
        case .week: return showWeek
        case .day: return showDay
        }
    }

    func setTile(_ k: TileKind, _ on: Bool) {
        switch k {
        case .year: showYear = on
        case .quarter: showQuarter = on
        case .month: showMonth = on
        case .week: showWeek = on
        case .day: showDay = on
        }
    }

    func build() -> Module {
        var m = Module(kind: kind, title: title.trimmingCharacters(in: .whitespacesAndNewlines))
        if let id = existingID { m.id = id }
        m.emoji = emoji.isEmpty ? "⏳" : emoji
        m.tintIndex = tintIndex
        m.date = date
        m.targetAge = targetAge
        m.showYear = showYear
        m.showQuarter = showQuarter
        m.showMonth = showMonth
        m.showWeek = showWeek
        m.showDay = showDay
        return m
    }
}
