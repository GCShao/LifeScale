import Foundation
import SwiftUI

// MARK: - 模块

enum ModuleKind: String, Codable, CaseIterable {
    case countdown
    case timeProgress
    case life
    case age

    var menuTitle: String {
        switch self {
        case .countdown: return "纪念日/倒计时"
        case .timeProgress: return "时间进度"
        case .life: return "人生进度"
        case .age: return "年龄"
        }
    }

    /// 只有纪念日/倒计时允许添加多个；其余三类面板上各留一份就够
    var allowsMultiple: Bool { self == .countdown }
}

/// 面板上的一个模块。全部可添加、编辑、删除。
struct Module: Identifiable, Codable {
    var id: UUID = UUID()
    var kind: ModuleKind
    var title: String
    var emoji: String = "⏳"
    var tintIndex: Int = 0
    /// countdown：目标日期；life / age：出生日期
    var date: Date = Date()
    /// life：预计寿命
    var targetAge: Int = 75

    // 时间进度子项
    var showYear = true
    var showQuarter = false
    var showMonth = true
    var showWeek = true
    var showDay = true
}

enum Palette {
    static let colors: [Color] = [.green, .purple, .red, .yellow, .brown, .blue, .mint, .pink]
    static func color(_ index: Int) -> Color {
        colors[max(0, min(colors.count - 1, index))]
    }
}

/// 时间进度的五个维度
enum TileKind: String, CaseIterable {
    case year, quarter, month, week, day

    var label: String {
        switch self {
        case .year: return "年进度"
        case .quarter: return "季进度"
        case .month: return "月进度"
        case .week: return "周进度"
        case .day: return "日进度"
        }
    }

    var short: String {
        switch self {
        case .year: return "今年"
        case .quarter: return "本季"
        case .month: return "本月"
        case .week: return "本周"
        case .day: return "今日"
        }
    }

    var tint: Color {
        switch self {
        case .year: return .blue
        case .quarter: return .orange
        case .month: return .indigo
        case .week: return .pink
        case .day: return .green
        }
    }

    func isOn(_ m: Module) -> Bool {
        switch self {
        case .year: return m.showYear
        case .quarter: return m.showQuarter
        case .month: return m.showMonth
        case .week: return m.showWeek
        case .day: return m.showDay
        }
    }

    func set(_ on: Bool, on m: inout Module) {
        switch self {
        case .year: m.showYear = on
        case .quarter: m.showQuarter = on
        case .month: m.showMonth = on
        case .week: m.showWeek = on
        case .day: m.showDay = on
        }
    }
}

// MARK: - 计算

enum LifeMetrics {
    /// 平均回归年长度，用来把「天数」换算成精确岁数
    static let daysPerYear: Double = 365.2425

    /// from → to 相差多少整天（to 在后为正）
    static func dayDiff(_ from: Date, _ to: Date, cal: Calendar) -> Int {
        cal.dateComponents([.day],
                           from: cal.startOfDay(for: from),
                           to: cal.startOfDay(for: to)).day ?? 0
    }

    /// 精确年龄（含小数），按天数换算
    static func exactAge(birth: Date, now: Date, cal: Calendar) -> Double {
        Double(dayDiff(birth, now, cal: cal)) / daysPerYear
    }

    /// 精确到秒的年龄（详情页实时跳动用）
    static func preciseAge(birth: Date, now: Date) -> Double {
        now.timeIntervalSince(birth) / 86400.0 / daysPerYear
    }

    /// 截断到两位小数（27.067 → 27.06）
    static func trunc2(_ v: Double) -> Double {
        floor(v * 100) / 100
    }

    /// 周一为一周第一天时，今天是本周第几天（0...6）
    static func mondayIndex(_ date: Date, cal: Calendar) -> Int {
        (cal.component(.weekday, from: date) + 5) % 7
    }
}

/// 年 / 季 / 月 / 周 / 日 五个维度的进度（0...1，带当天时间的小数部分）
struct TimeProgress {
    var year: Double
    var quarter: Double
    var month: Double
    var week: Double
    var day: Double
    var yearDaysLeft: Int
    var quarterDaysLeft: Int
    var monthDaysLeft: Int
    var weekDaysLeft: Int
    var hoursLeft: Int

    func progress(_ k: TileKind) -> Double {
        switch k {
        case .year: return year
        case .quarter: return quarter
        case .month: return month
        case .week: return week
        case .day: return day
        }
    }

    func note(_ k: TileKind) -> String {
        switch k {
        case .year: return yearDaysLeft > 0 ? "还剩 \(yearDaysLeft) 天" : "最后一天"
        case .quarter: return quarterDaysLeft > 0 ? "还剩 \(quarterDaysLeft) 天" : "最后一天"
        case .month: return monthDaysLeft > 0 ? "还剩 \(monthDaysLeft) 天" : "最后一天"
        case .week: return weekDaysLeft > 0 ? "还剩 \(weekDaysLeft) 天" : "最后一天"
        case .day: return hoursLeft > 0 ? "还剩 \(hoursLeft) 小时" : "最后 1 小时"
        }
    }

    static func current(now: Date, cal: Calendar) -> TimeProgress {
        let startOfDay = cal.startOfDay(for: now)
        let dayP = now.timeIntervalSince(startOfDay) / 86400.0
        let yearNum = cal.component(.year, from: now)

        let dayOfYear = cal.ordinality(of: .day, in: .year, for: now) ?? 1
        let daysInYear = cal.range(of: .day, in: .year, for: now)?.count ?? 365
        let dayOfMonth = cal.component(.day, from: now)
        let daysInMonth = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        let weekdayIdx = LifeMetrics.mondayIndex(now, cal: cal)
        let hour = cal.component(.hour, from: now)

        let qIndex = (cal.component(.month, from: now) - 1) / 3
        let qStart = cal.date(from: DateComponents(year: yearNum, month: qIndex * 3 + 1, day: 1)) ?? startOfDay
        let qEnd = cal.date(byAdding: .month, value: 3, to: qStart) ?? startOfDay
        let daysInQuarter = cal.dateComponents([.day], from: qStart, to: qEnd).day ?? 90
        let dayOfQuarter = cal.dateComponents([.day], from: qStart, to: startOfDay).day ?? 0

        return TimeProgress(
            year: (Double(dayOfYear) - 1 + dayP) / Double(daysInYear),
            quarter: (Double(dayOfQuarter) + dayP) / Double(daysInQuarter),
            month: (Double(dayOfMonth) - 1 + dayP) / Double(daysInMonth),
            week: (Double(weekdayIdx) + dayP) / 7.0,
            day: dayP,
            yearDaysLeft: daysInYear - dayOfYear,
            quarterDaysLeft: daysInQuarter - dayOfQuarter - 1,
            monthDaysLeft: daysInMonth - dayOfMonth,
            weekDaysLeft: 6 - weekdayIdx,
            hoursLeft: 23 - hour
        )
    }
}

// MARK: - 格式化

enum Fmt {
    private static let ymd: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日"
        return f
    }()

    static func dateString(_ d: Date) -> String { ymd.string(from: d) }

    static func ageString(_ exact: Double) -> String {
        String(format: "%.2f", LifeMetrics.trunc2(exact))
    }

    /// 详情页的高精度数字，位数固定，方便看它一点点跳
    static func fixed(_ v: Double, _ digits: Int) -> String {
        String(format: "%.\(digits)f", v)
    }

    static func percent(_ p: Double) -> Int {
        Int((max(0, min(1, p)) * 100).rounded())
    }

    /// 百分比保留两位小数（截断，不四舍五入）：0.36089 → "36.08"
    static func percentString(_ p: Double) -> String {
        String(format: "%.2f", LifeMetrics.trunc2(max(0, min(1, p)) * 100))
    }
}
