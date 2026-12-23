import XCTest
@testable import ConfigurationSupport

final class SwipePositionTests: XCTestCase {
    func testDefaultMultiplierSpacesStepsEvenly() {
        for (distance, expected) in [(0.4, 0), (0.6, 1), (1.1, 2), (-1.6, -3)] as [(Float, Int)] {
            XCTAssertEqual(swipePosition(distance: distance, threshold: 0.5, multiplier: 1), expected)
        }
    }

    func testMultiplierOnlyAffectsStepsAfterTheFirst() {
        for (distance, expected) in [(0.4, 0), (0.6, 1), (2.9, 1), (3.1, 2), (-0.6, -1), (-5.6, -3)] as [(Float, Int)] {
            XCTAssertEqual(swipePosition(distance: distance, threshold: 0.5, multiplier: 5), expected)
        }
    }
}
