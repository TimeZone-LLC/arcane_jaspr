import XCTest
import integration_test

final class RunnerTests: XCTestCase {
    @MainActor
    func testShowcase() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["ARCANE_INTEGRATION"] == "1")
        let plugin = IntegrationTestPlugin.instance()
        let finished = NSPredicate { _, _ in plugin.testResults != nil }
        let ready = XCTNSPredicateExpectation(predicate: finished, object: plugin)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 300), .completed)
        let results = try XCTUnwrap(plugin.testResults)
        XCTAssertFalse(results.isEmpty)
        for (name, outcome) in results {
            XCTAssertEqual(outcome, "success", name)
        }
    }
}
