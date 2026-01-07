# AutoTest iOS SDK

用于自动化测试录制的 iOS 原生 SDK (Swift)。

## 快速接入

### Step 1: 添加依赖

**方式 A: Swift Package Manager (推荐)**

1. Xcode → File → Add Packages
2. 输入仓库地址: `https://github.com/rinkany/autotest-ios-sdk.git`
3. 选择版本并添加

**方式 B: 本地导入**

1. 将 `autotest-ios-sdk` 目录拖入项目
2. 或在 `Package.swift` 中添加本地依赖

### Step 2: 初始化 SDK

在 `AppDelegate` 中初始化:

```swift
import AutoTestSDK

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        // 初始化 AutoTest SDK（仅 Debug 模式生效）
        AutoTestSDK.shared.initialize()
        
        return true
    }
}
```

### Step 3: 添加调试入口

在设置页面或调试菜单添加入口:

```swift
// SwiftUI
Button("AutoTest 录制") {
    AutoTestSDK.shared.showConfigDialog(from: self)
}

// UIKit
@IBAction func showAutoTestConfig(_ sender: Any) {
    AutoTestSDK.shared.showConfigDialog(from: self)
}
```

## 给元素添加 UID（推荐）

使用 `accessibilityIdentifier` 为关键元素添加 UID:

```swift
// UIKit
button.accessibilityIdentifier = "login_submit_btn"
textField.accessibilityIdentifier = "login_phone_input"

// SwiftUI
Button("登录") { ... }
    .accessibilityIdentifier("login_submit_btn")
```

## Release 安全

SDK 使用 `#if DEBUG` 编译条件，Release 包：

- ✅ 所有代码被编译器剔除
- ✅ 不连接任何网络
- ✅ 不收集任何数据
- ✅ 对包体积零影响

## 连接方式

### USB 连接（推荐）

```bash
# 先安装 iproxy
brew install libimobiledevice

# 启动端口转发
iproxy 8765 8765
```

App 配置 IP: `127.0.0.1`

### WiFi 连接

App 配置 IP: 电脑局域网 IP（如 `192.168.1.100`）

## Info.plist 配置

添加以下配置允许本地网络连接:

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>用于连接 AutoTest 录制服务</string>

<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```

## API 参考

```swift
// 初始化
AutoTestSDK.shared.initialize()

// 显示配置弹窗
AutoTestSDK.shared.showConfigDialog(from: viewController)

// 连接 Workbench
AutoTestSDK.shared.connect(host: "192.168.1.100", port: 8765)

// 开始/停止录制
AutoTestSDK.shared.startRecording()
AutoTestSDK.shared.stopRecording()

// 查询状态
AutoTestSDK.shared.isConnected
AutoTestSDK.shared.isRecording

// 设置当前页面
EventRecorder.shared.setCurrentPage("login_page")

// 手动记录事件
EventRecorder.shared.recordTap(uid: "btn", className: "UIButton", x: 100, y: 200)
EventRecorder.shared.recordInput(uid: "input", value: "text", isSensitive: false)
```
