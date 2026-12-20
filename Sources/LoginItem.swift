import Foundation

/// 开机自启：写 ~/Library/LaunchAgents 下的 plist。
/// 不用 SMAppService —— ad-hoc 签名的应用放在 /Applications 时注册会被系统拒绝（Operation not permitted）。
enum LoginItem {
    static let label = "local.lifescale.app"

    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var executablePath: String {
        Bundle.main.executablePath ?? ""
    }

    /// 只看 plist 在不在，不做 bootout/bootstrap —— 那会把当前正在运行的自己杀掉 / 拉起第二个实例
    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    static func enable() throws {
        guard !executablePath.isEmpty else {
            throw NSError(domain: "LoginItem", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "找不到可执行文件路径"])
        }
        try FileManager.default.createDirectory(at: plistURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": [executablePath],
            "RunAtLoad": true,
            "ProcessType": "Interactive"
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist,
                                                      format: .xml, options: 0)
        try data.write(to: plistURL)
    }

    static func disable() {
        try? FileManager.default.removeItem(at: plistURL)
    }
}
