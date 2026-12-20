# 人生刻度 LifeScale

一个极简的 macOS 菜单栏应用：把「你活到 75 岁的进度」「出生天数 / 年龄」「纪念日与倒计时」放在菜单栏里，随时看一眼。

原生 Swift + AppKit + SwiftUI，无第三方依赖，无广告，无内购，数据只存本机。

## 特性

- **菜单栏常驻**，无 Dock 图标，支持开机自启。
- **菜单栏图标就是人生进度环**，弧长 = 你到目标年龄的进度。
- **四种模块**，可自由增删：
  - 人生进度（百分比，保留两位小数）
  - 年龄（精确到两位小数）
  - 时间进度（年 / 季 / 月 / 周 / 日，逐项开关）
  - 纪念日 / 倒计时（可添加多个）
- **除纪念日外，每种模块只能存在一份**，避免重复添加。
- **详情页数字实时跳动**：面板关闭时每 30 秒刷新一次（纯日期计算），打开详情页时提升到 30 次/秒，关闭即停。
- 所有模块都可以删除，删掉后可以重新添加。

## 系统要求

- macOS 14 及以上
- 构建只需要 Command Line Tools，**不需要 Xcode**

## 构建与安装

```bash
./build.sh                          # 产物：build/LifeScale.app
cp -R build/LifeScale.app /Applications/
open -a /Applications/LifeScale.app
```

`build.sh` 做三件事：用 `swiftc` 编译 `Sources/*.swift`、用 `Tools/main.swift` 生成应用图标、做 ad-hoc 签名。

## 目录结构

```
LifeScale/
├── build.sh          构建脚本
├── Info.plist        应用元信息（LSUIElement = 菜单栏应用）
├── Sources/          应用全部源码
│   ├── LifeScaleApp.swift      入口，MenuBarExtra
│   ├── Store.swift             数据中枢：增删改查、去重、刷新计时、图标
│   ├── Models.swift            数据结构与日期 / 百分比计算
│   ├── ModuleDraft.swift       新增 / 编辑草稿
│   ├── PopoverView.swift       主面板
│   ├── ModuleDetailView.swift  模块详情页
│   ├── ModuleEditorView.swift  模块配置页
│   ├── Components.swift        进度环、大数字等通用组件
│   ├── MenuBarIcon.swift       菜单栏 18px 进度环
│   └── LoginItem.swift         开机自启（LaunchAgent）
└── Tools/
    └── main.swift              应用图标生成器
```

## 数据存储

全部数据存在 `UserDefaults`（`~/Library/Preferences/local.lifescale.app.plist`），模块以 JSON 编码。不联网，不上传。

卸载时删掉应用和这个 plist 即可，不会留下其他文件。

## 开机自启

在应用的齿轮菜单里开关。实现方式是写入 `~/Library/LaunchAgents/local.lifescale.app.plist`，不依赖 `SMAppService`，因此 ad-hoc 签名的应用放在 `/Applications` 也能用。

## 实现上的两个取舍

- **不使用 `@State`**：Command Line Tools 缺少 SwiftUI 宏插件，`@State` 无法展开，状态统一放在 `ObservableObject` 里。
- **菜单栏窗口内不使用 `.sheet` / `.alert`**：非模态的菜单栏窗口里它们不可靠，新增、编辑、详情、删除确认全部做成页内切换。

## 许可

按需自行添加（如 MIT）。本仓库未附带许可证文件。
