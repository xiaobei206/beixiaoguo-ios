import Foundation
import Network
import Observation
#if canImport(UIKit)
import UIKit
#endif
import Darwin

public typealias PhoneHandoffCompletion = @MainActor (Bool, String) -> Void

private final class RelayReadBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()

    func append(_ value: Data?) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let value { data.append(value) }
        return data.count <= HandoffProtocolV1.maxRequestBytes
    }

    func takeLine() -> Data? {
        lock.lock()
        defer { lock.unlock() }
        guard let end = data.firstIndex(of: 0x0A) else { return nil }
        return Data(data[..<end])
    }
}

@MainActor
private final class HandoffCompletionGate {
    private var didFinish = false
    func finish(_ operation: () -> Void) {
        guard !didFinish else { return }
        didFinish = true
        operation()
    }
}

/// Foreground-only receiver using the common protocol-v1 JSON-lines contract.
@MainActor
@Observable
public final class PhoneHandoffReceiver: @unchecked Sendable {
    public var onPlay: ((HandoffPlayRequestV1, PhoneHandoffCompletion) -> Void)?
    public var onError: ((String) -> Void)?

    private var listener: NWListener?
    private let queue = DispatchQueue(label: "beixiaoguo.handoff.receiver")
    private let deviceID: String
    private let shortCode: String
    private var recentTransferIDs: [String] = []

    private var currentDeviceType: String {
        #if canImport(UIKit)
        return UIDevice.current.userInterfaceIdiom == .pad ? "tablet" : "phone"
        #else
        return "phone"
        #endif
    }

    public init() {
        let defaults = UserDefaults.standard
        if let stored = defaults.string(forKey: "beixiaoguo.handoff.deviceID"), !stored.isEmpty {
            deviceID = stored
        } else {
            let value = UUID().uuidString.lowercased()
            defaults.set(value, forKey: "beixiaoguo.handoff.deviceID")
            deviceID = value
        }
        if let stored = defaults.string(forKey: "beixiaoguo.handoff.shortCode"), stored.count == 4 {
            shortCode = stored
        } else {
            let value = String(Int.random(in: 1000...9999))
            defaults.set(value, forKey: "beixiaoguo.handoff.shortCode")
            shortCode = value
        }
    }

    public func start() {
        guard listener == nil else { return }
        do {
            let newListener = try NWListener(using: .tcp)
            let model = HandoffDeviceIdentity.currentModelName
            var txt = NWTXTRecord()
            txt["deviceid"] = deviceID
            txt["label"] = model
            txt["manufacturer"] = "Apple"
            txt["model"] = model
            txt["code"] = shortCode
            txt["protocol"] = String(HandoffProtocolV1.version)
            newListener.service = NWListener.Service(
                name: "Beixiaoguo-\(shortCode)",
                type: "_kaixinguo-handoff._tcp",
                domain: nil,
                txtRecord: txt
            )
            newListener.newConnectionHandler = { [weak self] connection in
                connection.start(queue: .main)
                Task { @MainActor [weak self] in self?.read(connection, buffer: RelayReadBuffer()) }
            }
            newListener.stateUpdateHandler = { [weak self] state in
                if case .failed(let error) = state {
                    Task { @MainActor [weak self] in
                        self?.listener?.cancel()
                        self?.listener = nil
                        self?.onError?(error.localizedDescription)
                    }
                }
            }
            listener = newListener
            newListener.start(queue: queue)
        } catch {
            onError?(error.localizedDescription)
        }
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    private func read(_ connection: NWConnection, buffer: RelayReadBuffer) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: HandoffProtocolV1.maxRequestBytes) {
            [weak self] data, _, complete, error in
            guard buffer.append(data) else {
                Task { @MainActor [weak self] in
                    self?.sendFailure(connection, transferID: "", message: "接力请求超过 8 KiB 限额")
                }
                return
            }
            if let line = buffer.takeLine() {
                Task { @MainActor [weak self] in self?.handle(line, connection: connection) }
            } else if error != nil || complete {
                connection.cancel()
            } else {
                Task { @MainActor [weak self] in self?.read(connection, buffer: buffer) }
            }
        }
    }

    private func handle(_ line: Data, connection: NWConnection) {
        // A device-info probe is explicitly side-effect-free and never reaches the player.
        if let transferID = HandoffProtocolV1.parseDeviceInfoRequest(line) {
            let model = HandoffDeviceIdentity.currentModelName
            let type = currentDeviceType
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
            guard let reply = HandoffProtocolV1.encodeDeviceInfoAck(
                transferID: transferID,
                deviceID: deviceID,
                shortCode: shortCode,
                displayName: model,
                manufacturer: "Apple",
                model: model,
                deviceType: type,
                appVersion: version
            ) else {
                connection.cancel()
                return
            }
            connection.send(content: reply, completion: .contentProcessed { _ in connection.cancel() })
            return
        }

        let rawTransferID = ((try? JSONSerialization.jsonObject(with: line)) as? [String: Any])?["transferId"] as? String ?? ""
        guard let request = HandoffProtocolV1.parsePlayRequest(line, expectedDeviceID: deviceID) else {
            sendFailure(connection, transferID: rawTransferID, message: "接力请求格式无效、目标不匹配或协议不兼容")
            return
        }
        guard rememberOnce(request.transferID) else {
            sendAck(connection, request: request, accepted: false, state: "duplicate", message: "重复的接力请求已忽略")
            return
        }
        guard let onPlay else {
            sendAck(connection, request: request, accepted: false, state: "failed", message: "当前应用未启用接力播放")
            return
        }

        let gate = HandoffCompletionGate()
        let completion: PhoneHandoffCompletion = { [weak self] accepted, message in
            guard let self else { return }
            gate.finish {
                self.sendAck(
                    connection,
                    request: request,
                    accepted: accepted,
                    state: accepted ? "playing" : "failed",
                    message: message
                )
            }
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 35_000_000_000)
            guard let self else { return }
            gate.finish {
                self.sendAck(connection, request: request, accepted: false, state: "timeout", message: "接力播放确认超时")
            }
        }
        onPlay(request, completion)
    }

    private func rememberOnce(_ transferID: String) -> Bool {
        guard !transferID.isEmpty, !recentTransferIDs.contains(transferID) else { return false }
        recentTransferIDs.append(transferID)
        if recentTransferIDs.count > 128 { recentTransferIDs.removeFirst(recentTransferIDs.count - 128) }
        return true
    }

    private func sendFailure(_ connection: NWConnection, transferID: String, message: String) {
        guard let payload = HandoffProtocolV1.encodePlayAck(
            transferID: transferID,
            accepted: false,
            state: "rejected",
            message: message,
            deviceID: deviceID,
            displayName: HandoffDeviceIdentity.currentModelName,
            deviceType: currentDeviceType,
            request: nil
        ) else {
            connection.cancel()
            return
        }
        connection.send(content: payload, completion: .contentProcessed { _ in connection.cancel() })
    }

    private func sendAck(
        _ connection: NWConnection,
        request: HandoffPlayRequestV1,
        accepted: Bool,
        state: String,
        message: String
    ) {
        guard let payload = HandoffProtocolV1.encodePlayAck(
            transferID: request.transferID,
            accepted: accepted,
            state: state,
            message: message,
            deviceID: deviceID,
            displayName: HandoffDeviceIdentity.currentModelName,
            deviceType: currentDeviceType,
            request: request
        ) else {
            connection.cancel()
            return
        }
        connection.send(content: payload, completion: .contentProcessed { _ in connection.cancel() })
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
            pointer.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(cString: $0)
            }
        }
    }
}
