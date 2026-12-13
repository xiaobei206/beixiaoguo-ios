import Foundation
import Network
import Observation
import UIKit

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
            var txt = NWTXTRecord()
            txt["deviceid"] = deviceID; txt["label"] = "贝小果 iOS"
            txt["manufacturer"] = "Apple"; txt["model"] = UIDevice.current.model
            txt["code"] = shortCode; txt["protocol"] = "1"
            newListener.service = NWListener.Service(name: "Beixiaoguo-\\(shortCode)", type: "_kaixinguo-handoff._tcp", domain: nil, txtRecord: txt)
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
