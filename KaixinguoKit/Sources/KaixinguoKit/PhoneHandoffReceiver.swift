import Foundation
import Network
import Observation

private final class RelayReadBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()
    func append(_ value: Data?) -> Bool {
        lock.lock(); defer { lock.unlock() }
        if let value { data.append(value) }
        return data.count <= 8192
    }
    func takeLine() -> Data? {
        lock.lock(); defer { lock.unlock() }
        guard let end = data.firstIndex(of: 0x0A) else { return nil }
        return Data(data[..<end])
    }
}

/// Foreground-only phone receiver for the common protocol-v1 handoff.
@MainActor
@Observable
public final class PhoneHandoffReceiver: @unchecked Sendable {
    public var onPlay: ((String, Int, Int64) -> Void)?
    public var onError: ((String) -> Void)?
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "beixiaoguo.handoff.receiver")
    private let deviceID: String
    private let shortCode: String

    public init() {
        let defaults = UserDefaults.standard
        if let stored = defaults.string(forKey: "beixiaoguo.handoff.deviceID"), !stored.isEmpty { deviceID = stored }
        else { let value = UUID().uuidString.lowercased(); defaults.set(value, forKey: "beixiaoguo.handoff.deviceID"); deviceID = value }
        if let stored = defaults.string(forKey: "beixiaoguo.handoff.shortCode"), stored.count == 4 { shortCode = stored }
        else { let value = String(Int.random(in: 1000...9999)); defaults.set(value, forKey: "beixiaoguo.handoff.shortCode"); shortCode = value }
    }

    public func start() {
        guard listener == nil else { return }
        do {
            let newListener = try NWListener(using: .tcp)
            let deviceModel = HandoffDeviceIdentity.currentModelName
            var txt = NWTXTRecord()
            txt["deviceid"] = deviceID; txt["label"] = deviceModel
            txt["manufacturer"] = "Apple"; txt["model"] = deviceModel
            txt["code"] = shortCode; txt["protocol"] = "1"
            newListener.service = NWListener.Service(name: "Beixiaoguo-\(shortCode)", type: "_kaixinguo-handoff._tcp", domain: nil, txtRecord: txt)
            newListener.newConnectionHandler = { [weak self] connection in
                connection.start(queue: .main)
                Task { @MainActor [weak self] in self?.receive(connection) }
            }
            newListener.stateUpdateHandler = { [weak self] state in
                if case .failed(let error) = state {
                    Task { @MainActor [weak self] in
                        self?.listener?.cancel(); self?.listener = nil; self?.onError?(error.localizedDescription)
                    }
                }
            }
            listener = newListener
            newListener.start(queue: queue)
        } catch { onError?(error.localizedDescription) }
    }

    public func stop() { listener?.cancel(); listener = nil }

    private func receive(_ connection: NWConnection) { read(connection, buffer: RelayReadBuffer()) }

    private func read(_ connection: NWConnection, buffer: RelayReadBuffer) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, complete, error in
            guard buffer.append(data) else {
                Task { @MainActor [weak self] in self?.reply(connection, "", false, "接力请求超过大小限制") }
                return
            }
            if let line = buffer.takeLine() {
                Task { @MainActor [weak self] in
                    guard let self, let request = self.parse(line) else {
                        self?.reply(connection, "", false, "接力请求格式无效或协议不兼容"); return
                    }
                    self.reply(connection, request.transferID, true, "已接收，正在加载剧集")
                    self.onPlay?(request.seriesID, request.episode, request.positionMs)
                }
            } else if error != nil || complete { connection.cancel() }
            else { Task { @MainActor [weak self] in self?.read(connection, buffer: buffer) } }
        }
    }

    private func parse(_ data: Data) -> (transferID: String, seriesID: String, episode: Int, positionMs: Int64)? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["protocol"] as? Int == 1, object["type"] as? String == "play",
              let transferID = object["transferId"] as? String, (1...64).contains(transferID.count),
              let target = object["targetDeviceId"] as? String, target == deviceID,
              let seriesID = object["seriesId"] as? String, !seriesID.isEmpty, seriesID.count <= 256,
              let episode = object["episode"] as? Int, (1...100_000).contains(episode),
              let position = object["positionMs"] as? NSNumber else { return nil }
        let value = position.int64Value
        guard (0...86_400_000).contains(value) else { return nil }
        return (transferID, seriesID, episode, value)
    }

    private func reply(_ connection: NWConnection, _ transferID: String, _ accepted: Bool, _ message: String) {
        let value: [String: Any] = ["protocol": 1, "transferId": transferID, "accepted": accepted, "message": message, "deviceId": deviceID]
        guard let data = try? JSONSerialization.data(withJSONObject: value) else { connection.cancel(); return }
        var line = data; line.append(0x0A)
        connection.send(content: line, completion: .contentProcessed { _ in connection.cancel() })
    }
}


/// Converts Apple's hardware identifier to the sales-facing model name used in relay lists.
enum HandoffDeviceIdentity {
    private static let names: [String: String] = [
        "iPhone12,1": "iPhone 11",
        "iPhone12,3": "iPhone 11 Pro",
        "iPhone12,5": "iPhone 11 Pro Max",
        "iPhone12,8": "iPhone SE (2nd generation)",
        "iPhone13,1": "iPhone 12 mini",
        "iPhone13,2": "iPhone 12",
        "iPhone13,3": "iPhone 12 Pro",
        "iPhone13,4": "iPhone 12 Pro Max",
        "iPhone14,2": "iPhone 13 Pro",
        "iPhone14,3": "iPhone 13 Pro Max",
        "iPhone14,4": "iPhone 13 mini",
        "iPhone14,5": "iPhone 13",
        "iPhone14,6": "iPhone SE (3rd generation)",
        "iPhone14,7": "iPhone 14",
        "iPhone14,8": "iPhone 14 Plus",
        "iPhone15,2": "iPhone 14 Pro",
        "iPhone15,3": "iPhone 14 Pro Max",
        "iPhone15,4": "iPhone 15",
        "iPhone15,5": "iPhone 15 Plus",
        "iPhone16,1": "iPhone 15 Pro",
        "iPhone16,2": "iPhone 15 Pro Max",
        "iPhone17,1": "iPhone 16 Pro",
        "iPhone17,2": "iPhone 16 Pro Max",
        "iPhone17,3": "iPhone 16",
        "iPhone17,4": "iPhone 16 Plus",
        "iPhone17,5": "iPhone 16e",
        "iPhone18,1": "iPhone 17 Pro",
        "iPhone18,2": "iPhone 17 Pro Max",
        "iPhone18,3": "iPhone 17",
        "iPhone18,4": "iPhone Air",
        "iPhone18,5": "iPhone 17e",
    ]

    static var currentModelName: String {
        modelName(for: hardwareIdentifier)
    }

    static func modelName(for identifier: String) -> String {
        if let name = names[identifier] { return name }
        if identifier.hasPrefix("iPad") { return "iPad" }
        if identifier.hasPrefix("iPhone") { return "iPhone" }
        return "Apple 设备"
    }

    private static var hardwareIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        return withUnsafePointer(to: &systemInfo.machine) { pointer in
            pointer.withMemoryRebound(to: CChar.self, capacity: MemoryLayout.size(ofValue: systemInfo.machine)) {
                String(cString: $0)
            }
        }
    }
}
