import Foundation

/// 录制事件模型
public struct RecordingEvent: Codable {
    let timestamp: Int64
    let type: String
    let target: [String: AnyCodable]
    let value: String?
    let duration: Int?
    let meta: [String: AnyCodable]
    
    enum CodingKeys: String, CodingKey {
        case timestamp, type, target, value, duration
        case meta = "_meta"
    }
    
    init(
        type: String,
        target: [String: Any?],
        value: String? = nil,
        duration: Int? = nil,
        meta: [String: Any?] = [:]
    ) {
        self.timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        self.type = type
        self.target = target.compactMapValues { $0 }.mapValues { AnyCodable($0) }
        self.value = value
        self.duration = duration
        self.meta = meta.compactMapValues { $0 }.mapValues { AnyCodable($0) }
    }
    
    func toJson() -> String? {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

/// 通用 Codable 包装器
public struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            value = NSNull()
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let float as Float:
            try container.encode(float)
        case let string as String:
            try container.encode(string)
        case let bool as Bool:
            try container.encode(bool)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}

/// 事件录制器
public final class EventRecorder {
    
    public static let shared = EventRecorder()
    
    private var currentPageUid: String?
    
    private init() {}
    
    /// 设置当前页面
    public func setCurrentPage(_ pageUid: String) {
        currentPageUid = pageUid
    }
    
    /// 记录点击事件
    public func recordTap(
        uid: String?,
        className: String? = nil,
        x: Float,
        y: Float,
        text: String? = nil
    ) {
        let event = RecordingEvent(
            type: "tap",
            target: [
                "uid": uid,
                "class": className,
                "text": text
            ],
            meta: [
                "context": "native",
                "position": [x, y],
                "page_uid": currentPageUid
            ]
        )
        
        EventSender.shared.send(event: event)
        print("[AutoTest] Tap: uid=\(uid ?? "nil"), pos=(\(x), \(y))")
    }
    
    /// 记录输入事件
    public func recordInput(
        uid: String?,
        value: String,
        className: String? = nil,
        isSensitive: Bool = false
    ) {
        let recordValue = isSensitive ? "***MASKED***" : value
        
        let event = RecordingEvent(
            type: "input",
            target: [
                "uid": uid,
                "class": className
            ],
            value: recordValue,
            meta: [
                "context": "native",
                "page_uid": currentPageUid,
                "sensitive": isSensitive
            ]
        )
        
        EventSender.shared.send(event: event)
        print("[AutoTest] Input: uid=\(uid ?? "nil"), value=\(recordValue)")
    }
    
    /// 记录长按事件
    public func recordLongPress(
        uid: String?,
        durationMs: Int,
        x: Float,
        y: Float,
        className: String? = nil
    ) {
        let event = RecordingEvent(
            type: "long_press",
            target: [
                "uid": uid,
                "class": className
            ],
            duration: durationMs,
            meta: [
                "context": "native",
                "position": [x, y]
            ]
        )
        
        EventSender.shared.send(event: event)
        print("[AutoTest] LongPress: uid=\(uid ?? "nil"), duration=\(durationMs)ms")
    }
    
    /// 记录滚动事件
    public func recordScroll(
        startX: Float,
        startY: Float,
        endX: Float,
        endY: Float,
        containerUid: String? = nil
    ) {
        let event = RecordingEvent(
            type: "scroll",
            target: [
                "uid": containerUid,
                "start_position": [startX, startY],
                "end_position": [endX, endY]
            ],
            meta: [
                "context": "native"
            ]
        )
        
        EventSender.shared.send(event: event)
        print("[AutoTest] Scroll: (\(startX),\(startY)) -> (\(endX),\(endY))")
    }
}
