import XCTest
@testable import KaixinguoKit

final class HandoffDeviceIdentityTests: XCTestCase {
    func testMapsCommonIPhoneHardwareIdentifiersToMarketingNames() {
        XCTAssertEqual(HandoffDeviceIdentity.modelName(for: "iPhone12,1"), "iPhone 11")
        XCTAssertEqual(HandoffDeviceIdentity.modelName(for: "iPhone14,3"), "iPhone 13 Pro Max")
        XCTAssertEqual(HandoffDeviceIdentity.modelName(for: "iPhone18,2"), "iPhone 17 Pro Max")
    }

    func testFallsBackToReadableDeviceFamilyForUnknownIdentifiers() {
        XCTAssertEqual(HandoffDeviceIdentity.modelName(for: "iPhone99,1"), "iPhone")
        XCTAssertEqual(HandoffDeviceIdentity.modelName(for: "iPad99,1"), "iPad")
    }
}
