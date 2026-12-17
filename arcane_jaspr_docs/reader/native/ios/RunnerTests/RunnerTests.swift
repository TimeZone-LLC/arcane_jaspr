import Foundation
import XCTest

final class RunnerTests: XCTestCase {
  func testReaderBundle() {
    let bundle = Bundle.main
    XCTAssertEqual(bundle.bundleIdentifier, "dev.arcane.docs")
    XCTAssertEqual(bundle.object(forInfoDictionaryKey: "CFBundleName") as? String, "Arcane Docs")
  }
}
