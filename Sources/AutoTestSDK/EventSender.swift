import Foundation
import Starscream

/// 事件发送器
///
/// 通过 WebSocket 发送录制事件到 Workbench
public final class EventSender: WebSocketDelegate {
    
    public static let shared = EventSender()
    
    private var socket: WebSocket?
    private var sessionId: String?
    
    /// 是否已连接
    public private(set) var isConnected = false
    
    // 离线缓冲区
    private var buffer: [RecordingEvent] = []
    private let maxBufferSize = 1000
    
    // 重连配置
    private var currentHost: String?
    private var currentPort: Int = 8765
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 5
    private let reconnectDelay: TimeInterval = 2.0
    
    private init() {}
    
    // MARK: - Public API
    
    /// 连接到 Workbench
    @discardableResult
    public func connect(host: String, port: Int) -> Bool {
        currentHost = host
        currentPort = port
        reconnectAttempts = 0
        
        return tryConnect()
    }
    
    private func tryConnect() -> Bool {
        guard let host = currentHost,
              let url = URL(string: "ws://\(host):\(currentPort)/recorder") else {
            return false
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        
        socket = WebSocket(request: request)
        socket?.delegate = self
        socket?.connect()
        
        return true
    }
    
    /// 断开连接
    public func disconnect() {
        socket?.disconnect()
        socket = nil
        isConnected = false
    }
    
    /// 开始录制会话
    public func startSession(id: String) {
        sessionId = id
        buffer.removeAll()
        
        if isConnected {
            let msg: [String: Any] = ["type": "start", "sessionId": id]
            sendJson(msg)
        }
    }
    
    /// 停止录制会话
    public func stopSession() {
        if isConnected, let sessionId = sessionId {
            let msg: [String: Any] = [
                "type": "stop",
                "sessionId": sessionId,
                "eventCount": buffer.count
            ]
            sendJson(msg)
        }
        sessionId = nil
    }
    
    /// 发送事件
    public func send(event: RecordingEvent) {
        if isConnected {
            let msg: [String: Any] = [
                "type": "event",
                "sessionId": sessionId ?? "",
                "event": event
            ]
            
            if let data = try? JSONEncoder().encode(event),
               let eventDict = try? JSONSerialization.jsonObject(with: data) {
                let fullMsg: [String: Any] = [
                    "type": "event",
                    "sessionId": sessionId ?? "",
                    "event": eventDict
                ]
                sendJson(fullMsg)
            }
        } else {
            addToBuffer(event)
        }
    }
    
    private func addToBuffer(_ event: RecordingEvent) {
        if buffer.count < maxBufferSize {
            buffer.append(event)
        }
    }
    
    private func flushBuffer() {
        guard !buffer.isEmpty else { return }
        
        print("[AutoTest] 发送缓冲区 \(buffer.count) 个事件")
        buffer.forEach { send(event: $0) }
        buffer.removeAll()
    }
    
    private func sendJson(_ dict: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let string = String(data: data, encoding: .utf8) else {
            return
        }
        socket?.write(string: string)
    }
    
    private func scheduleReconnect() {
        guard reconnectAttempts < maxReconnectAttempts else {
            print("[AutoTest] 达到最大重连次数，使用离线模式")
            return
        }
        
        reconnectAttempts += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + reconnectDelay) { [weak self] in
            print("[AutoTest] 尝试重连... 第 \(self?.reconnectAttempts ?? 0) 次")
            self?.tryConnect()
        }
    }
    
    // MARK: - WebSocketDelegate
    
    public func didReceive(event: WebSocketEvent, client: WebSocketClient) {
        switch event {
        case .connected:
            isConnected = true
            reconnectAttempts = 0
            print("[AutoTest] ✅ 已连接到 Workbench")
            flushBuffer()
            
        case .disconnected(let reason, _):
            isConnected = false
            print("[AutoTest] WebSocket 断开: \(reason)")
            scheduleReconnect()
            
        case .text(let string):
            handleMessage(string)
            
        case .error(let error):
            isConnected = false
            print("[AutoTest] WebSocket 错误: \(error?.localizedDescription ?? "unknown")")
            scheduleReconnect()
            
        default:
            break
        }
    }
    
    private func handleMessage(_ message: String) {
        guard let data = message.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = dict["type"] as? String else {
            return
        }
        
        switch type {
        case "session_created":
            sessionId = dict["sessionId"] as? String
            print("[AutoTest] 会话已创建: \(sessionId ?? "")")
        case "ack":
            break
        case "error":
            print("[AutoTest] 服务端错误: \(dict["message"] ?? "")")
        default:
            break
        }
    }
}
