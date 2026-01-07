import UIKit

/// 配置弹窗
///
/// 允许测试人员输入 Workbench IP 地址
public final class ConfigDialog {
    
    public static func show(from viewController: UIViewController) {
        let alert = UIAlertController(
            title: "🔧 AutoTest 配置",
            message: nil,
            preferredStyle: .alert
        )
        
        // Host 输入框
        alert.addTextField { textField in
            textField.placeholder = "Workbench IP (如 192.168.1.100)"
            textField.text = AutoTestSDK.shared.getHost()
            textField.keyboardType = .decimalPad
        }
        
        // Port 输入框
        alert.addTextField { textField in
            textField.placeholder = "端口 (默认 8765)"
            textField.text = String(AutoTestSDK.shared.getPort())
            textField.keyboardType = .numberPad
        }
        
        // 状态信息
        let statusMessage = """
        
        连接状态: \(AutoTestSDK.shared.isConnected ? "🟢 已连接" : "⚪ 未连接")
        录制状态: \(AutoTestSDK.shared.isRecording ? "🔴 录制中" : "⚪ 未录制")
        
        💡 提示:
        USB 连接: 127.0.0.1
        WiFi 连接: 电脑局域网 IP
        """
        alert.message = statusMessage
        
        // 保存并连接
        alert.addAction(UIAlertAction(title: "保存并连接", style: .default) { _ in
            guard let host = alert.textFields?[0].text?.trimmingCharacters(in: .whitespaces),
                  !host.isEmpty else {
                return
            }
            let port = Int(alert.textFields?[1].text ?? "") ?? 8765
            AutoTestSDK.shared.connect(host: host, port: port)
        })
        
        // 录制控制
        if AutoTestSDK.shared.isRecording {
            alert.addAction(UIAlertAction(title: "停止录制", style: .destructive) { _ in
                AutoTestSDK.shared.stopRecording()
            })
        } else if AutoTestSDK.shared.isConnected {
            alert.addAction(UIAlertAction(title: "开始录制", style: .default) { _ in
                AutoTestSDK.shared.startRecording()
            })
        }
        
        // 取消
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        
        viewController.present(alert, animated: true)
    }
}
