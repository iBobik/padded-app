import XCTest
@testable import BoundedModel

final class ModelTests: XCTestCase {
    func testEveryHeaderPrefixRefusesBeforeOutput() {
        let valid: [UInt8] = [80, 77, 1, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 8,
                              0, 1, 0, 4, 1, 2, 3, 4]
        for length in 0..<16 {
            let result = BoundedModel.frame(Array(valid.prefix(length)))
            XCTAssertEqual(result, Observation("refuse:truncated-header"))
        }
        XCTAssertEqual(BoundedModel.frame(valid),
                       Observation("accept:synthetic-pixels", allocatedOutput: true))
    }

    func testPolicyNeverConfersNativeTrust() {
        let result = BoundedModel.policy(endpoint: "model-valid", auth: "model-valid",
            proof: "model-valid", downgrade: false, fallback: "none")
        XCTAssertEqual(result.outcome, "accept:symbolic-gates")
        XCTAssertFalse(result.trusted)
        for fallback in ["console", "anonymous", "error", "unknown"] {
            XCTAssertEqual(BoundedModel.policy(endpoint: "model-valid", auth: "model-valid",
                proof: "model-valid", downgrade: false, fallback: fallback), Observation("refuse:fallback"))
        }
    }
}
