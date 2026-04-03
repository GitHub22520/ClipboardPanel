import Foundation
import XCTest
@testable import ClipboardPanelKit

final class SensitiveContentEvaluatorTests: XCTestCase {
    func testDetectsPrivateKeyMaterial() {
        let evaluator = SensitiveContentEvaluator()
        XCTAssertTrue(evaluator.isSensitive(text: "-----BEGIN PRIVATE KEY-----\nabc"))
    }

    func testDetectsJWT() {
        let evaluator = SensitiveContentEvaluator()
        XCTAssertTrue(evaluator.isSensitive(text: "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.c2lnbmF0dXJl"))
    }

    func testAllowsOrdinaryText() {
        let evaluator = SensitiveContentEvaluator()
        XCTAssertFalse(evaluator.isSensitive(text: "Hello from clipboard panel"))
    }
}
