import UIKit
import Foundation

/// AutoTest 录制 SDK 主入口
///
/// 使用方法:
/// ```swift
/// // AppDelegate.didFinishLaunching 中初始化
/// AutoTestSDK.shared.initialize()
///
/// // 显示配置弹窗
/// AutoTestSDK.shared.showConfigDialog(from: viewController)
/// ```
public final class AutoTestSDK {
    
    /// 单例
    public static let shared = AutoTestSDK()
    
    /// 仅在 Debug 模式下启用
    public var isEnabled: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
    
    /// 是否正在录制
    public private(set) var isRecording = false
    
    /// 是否已连接
    public var isConnected: Bool {
        return EventSender.shared.isConnected
    }
    
    // 配置存储 Keys
    private let hostKey = "autotest_workbench_host"
    private let portKey = "autotest_workbench_port"
    
    private init() {}
    
    // MARK: - Public API
    
    /// 初始化 SDK
    public func initialize() {
        guard isEnabled else {
            print("[AutoTest] SDK 在 Release 模式下禁用")
            return
        }
        
        print("[AutoTest] SDK 初始化完成")
        
        // 自动连接
        if let host = getHost(), !host.isEmpty {
            connect(host: host, port: getPort())
        }
        
        // 安装全局手势监听
        setupGlobalGestureCapture()
    }
    
    /// 显示配置弹窗
    public func showConfigDialog(from viewController: UIViewController) {
        guard isEnabled else { return }
        ConfigDialog.show(from: viewController)
    }
    
    /// 连接到 Workbench
    @discardableResult
    public func connect(host: String, port: Int = 8765) -> Bool {
        guard isEnabled else { return false }
        
        saveConfig(host: host, port: port)
        return EventSender.shared.connect(host: host, port: port)
    }
    
    /// 断开连接
    public func disconnect() {
        guard isEnabled else { return }
        EventSender.shared.disconnect()
    }
    
    /// 开始录制
    public func startRecording(sessionId: String? = nil) {
        guard isEnabled else { return }
        
        let id = sessionId ?? "rec_\(Int(Date().timeIntervalSince1970 * 1000))"
        isRecording = true
        EventSender.shared.startSession(id: id)
        
        print("[AutoTest] 🔴 开始录制: \(id)")
    }
    
    /// 停止录制
    public func stopRecording() {
        guard isEnabled else { return }
        
        isRecording = false
        EventSender.shared.stopSession()
        
        print("[AutoTest] ⏹ 停止录制")
    }
    
    // MARK: - Config Storage
    
    func saveConfig(host: String, port: Int) {
        UserDefaults.standard.set(host, forKey: hostKey)
        UserDefaults.standard.set(port, forKey: portKey)
    }
    
    func getHost() -> String? {
        return UserDefaults.standard.string(forKey: hostKey)
    }
    
    func getPort() -> Int {
        let port = UserDefaults.standard.integer(forKey: portKey)
        return port > 0 ? port : 8765
    }
    
    // MARK: - Gesture Capture
    
    private func setupGlobalGestureCapture() {
        // 使用 Method Swizzling 捕获触摸事件
        UIWindow.swizzleSendEvent()
    }
}

// MARK: - UIWindow Extension for Touch Capture

extension UIWindow {
    
    private static var swizzled = false
    
    static func swizzleSendEvent() {
        guard !swizzled else { return }
        swizzled = true
        
        let originalSelector = #selector(UIWindow.sendEvent(_:))
        let swizzledSelector = #selector(UIWindow.autotest_sendEvent(_:))
        
        guard let originalMethod = class_getInstanceMethod(UIWindow.self, originalSelector),
              let swizzledMethod = class_getInstanceMethod(UIWindow.self, swizzledSelector) else {
            return
        }
        
        method_exchangeImplementations(originalMethod, swizzledMethod)
    }
    
    @objc func autotest_sendEvent(_ event: UIEvent) {
        // 调用原始方法
        autotest_sendEvent(event)
        
        // 如果正在录制，捕获触摸事件
        guard AutoTestSDK.shared.isRecording,
              let touches = event.allTouches else {
            return
        }
        
        for touch in touches {
            if touch.phase == .ended {
                let location = touch.location(in: self)
                let hitView = hitTest(location, with: event)
                
                let uid = hitView?.accessibilityIdentifier
                let className = hitView.map { String(describing: type(of: $0)) }
                
                EventRecorder.shared.recordTap(
                    uid: uid,
                    className: className,
                    x: Float(location.x),
                    y: Float(location.y)
                )
            }
        }
    }
}
