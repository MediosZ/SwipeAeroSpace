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

    func testDefaultMultiplierMatchesEvenSpacing() {
        let threshold: Float = 0.05
        for i in -100...100 {
            // Offset from the exact boundaries, where rounding may differ.
            let distance = (Float(i) + 0.5) * 0.01
            XCTAssertEqual(
                swipePosition(distance: distance, threshold: threshold, multiplier: 1),
                Int(distance / threshold), "distance \(distance)"
            )
        }
    }

    func testOutOfRangeMultipliers() {
        for multiplier in [0, -3, 0.01, .nan] as [Float] {
            XCTAssertEqual(
                swipePosition(distance: 0.62, threshold: 0.5, multiplier: multiplier),
                swipePosition(distance: 0.62, threshold: 0.5, multiplier: 0.1)
            )
        }
        for multiplier in [Float.infinity, .greatestFiniteMagnitude] {
            XCTAssertEqual(swipePosition(distance: 1, threshold: 0.5, multiplier: multiplier), 1)
        }
    }

    func testConfigRejectsInvalidMultipliers() {
        for value in ["0", "-1", "nan", "inf"] {
            XCTAssertThrowsError(try Configuration.parse("stepMultiplier = \(value)"), value)
        }
    }
}
