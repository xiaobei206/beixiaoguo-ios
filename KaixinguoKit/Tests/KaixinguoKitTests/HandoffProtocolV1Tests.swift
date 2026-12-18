import Foundation
import XCTest
@testable import KaixinguoKit

final class HandoffProtocolV1Tests: XCTestCase {
    private func json(_ value: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: value)
    }

    func testDeviceInfoProbeIsSideEffectFreeAndRequiresProtocolV1() throws {
        let valid = try json(["protocol": 1, "type": "device_info", "transferId": "probe-123"])
        XCTAssertEqual(HandoffProtocolV1.parseDeviceInfoRequest(valid), "probe-123")

        let wrongProtocol = try json(["protocol": 2, "type": "device_info", "transferId": "probe-123"])
        XCTAssertNil(HandoffProtocolV1.parseDeviceInfoRequest(wrongProtocol))

        let playRequest = try json(["protocol": 1, "type": "play", "transferId": "probe-123"])
        XCTAssertNil(HandoffProtocolV1.parseDeviceInfoRequest(playRequest))
    }

    func testPlayRequestAcceptsSevenDaysAndRejectsBeyondLimit() throws {
        let base: [String: Any] = [
            "protocol": 1, "type": "play", "transferId": "transfer-1",
            "targetDeviceId": "target-device", "seriesId": "series-7",
            "seriesTitle": "测试短剧", "episode": 31,
            "senderName": "电视测试", "senderDeviceId": "sender-device",
            "senderDeviceType": "phone", "senderPlatform": "ios"
        ]
        var valid = base
        valid["positionMs"] = HandoffProtocolV1.maxPositionMs
        let request = HandoffProtocolV1.parsePlayRequest(try json(valid), expectedDeviceID: "target-device")
        XCTAssertEqual(request?.episode, 31)
        XCTAssertEqual(request?.positionMs, HandoffProtocolV1.maxPositionMs)

        valid["positionMs"] = HandoffProtocolV1.maxPositionMs + 1
        XCTAssertNil(HandoffProtocolV1.parsePlayRequest(try json(valid), expectedDeviceID: "target-device"))

        valid["positionMs"] = 1000
        XCTAssertNil(HandoffProtocolV1.parsePlayRequest(try json(valid), expectedDeviceID: "another-device"))
    }

    func testNonPlayingAckCannotBeReportedAsSuccess() throws {
        let reply: [String: Any] = [
            "protocol": 1, "type": "play_ack", "transferId": "transfer-1",
            "accepted": true, "state": "loading", "deviceId": "target-device",
            "message": "accepted"
        ]
        let ack = HandoffProtocolV1.parsePlayAck(reply, expectedTransferID: "transfer-1", expectedDeviceID: "target-device")
        XCTAssertEqual(ack?.accepted, false)
        XCTAssertEqual(ack?.state, "loading")
    }
}
