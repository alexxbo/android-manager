import XCTest
@testable import AndroidManagerCore

/// Intent: ask for a GitHub star once, after the 3rd successful operation, and never again after an answer.
final class StarRequestTests: XCTestCase {
    func testStaysHiddenBeforeThe3rdSuccess() {
        XCTAssertFalse(StarRequest.shouldShow(successes: 0, answered: false))
        XCTAssertFalse(StarRequest.shouldShow(successes: 2, answered: false))
    }

    func testShowsFromThe3rdSuccessWhileUnanswered() {
        XCTAssertTrue(StarRequest.shouldShow(successes: 3, answered: false))
        // Unanswered at quit: it comes back at the next launch with the count already past 3.
        XCTAssertTrue(StarRequest.shouldShow(successes: 7, answered: false))
    }

    func testNeverShowsAgainOnceAnswered() {
        XCTAssertFalse(StarRequest.shouldShow(successes: 3, answered: true))
        XCTAssertFalse(StarRequest.shouldShow(successes: 50, answered: true))
    }
}
