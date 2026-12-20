import SwiftUI

@main
struct LifeScaleApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        // 菜单栏常驻：点开是一个窗口式面板
        MenuBarExtra {
            PopoverView()
                .environmentObject(store)
        } label: {
            Image(nsImage: store.iconImage)
        }
        .menuBarExtraStyle(.window)
    }
}
