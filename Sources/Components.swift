import SwiftUI

/// 通用进度环
/// 注意：不要加 .animation —— 弧线在动画事务里会被渲染成满圈。
struct RingProgress: View {
    var progress: Double
    var size: CGFloat = 34
    var lineWidth: CGFloat = 4
    var tint: Color = .green

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.0001, min(1, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
    }
}

/// 右侧的大数字 + 小单位
struct BigValue: View {
    var value: String
    var unit: String

    /// 位数多了自动缩小字号，避免把左侧副标题挤到截断
    private var fontSize: CGFloat {
        switch value.count {
        case 0...3: return 27
        case 4...5: return 24
        default: return 22
        }
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: -2) {
            Text(value)
                .font(.system(size: fontSize, weight: .regular, design: .default))
                .monospacedDigit()
            Text(unit)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .fixedSize()
    }
}

/// 列表行统一的按下反馈
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.55 : 1)
    }
}

/// 配置页里的顶栏：左返回、中标题、右保存
struct PageBar: View {
    let title: String
    let onBack: () -> Void
    let onSave: (() -> Void)?

    var body: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28, alignment: .leading)
            }
            .buttonStyle(.plain)

            Spacer()
            Text(title)
                .font(.system(size: 15, weight: .semibold))
            Spacer()

            if let onSave {
                Button(action: onSave) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28, alignment: .trailing)
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 28, height: 28)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

/// 颜色色板
struct SwatchRow: View {
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Array(Palette.colors.enumerated()), id: \.offset) { idx, color in
                Button {
                    selection = idx
                } label: {
                    Circle()
                        .fill(color)
                        .frame(width: 18, height: 18)
                        .overlay(
                            Circle()
                                .stroke(Color.primary.opacity(selection == idx ? 0.9 : 0),
                                        lineWidth: 2)
                                .padding(-3)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// 配置页里的一行：小标签 + 右侧控件
struct FieldRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 13))
            Spacer(minLength: 8)
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }
}
