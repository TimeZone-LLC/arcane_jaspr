import XCTest

final class NavigationTests: XCTestCase {
    @MainActor
    func testSharedRoutesFromLinks() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["Add session"].waitForExistence(timeout: 20))
        app.buttons["Add session"].tap()
        XCTAssertTrue(app.staticTexts["1 completed"].waitForExistence(timeout: 5))
        // XCUIApplication.open launches a fresh process. Use the running app
        // for this step so the previous session must survive the link.
        XCUIDevice.shared.system.open(try XCTUnwrap(URL(string: "dev.arcane.showcase://app/gallery")))
        let open = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Open"]
        if open.waitForExistence(timeout: 2) {
            open.tap()
        }
        XCTAssertTrue(app.buttons["primary"].waitForExistence(timeout: 30))
        app.buttons["Dashboard"].tap()
        XCTAssertTrue(app.staticTexts["1 completed"].waitForExistence(timeout: 5))
        app.terminate()
        app.open(try XCTUnwrap(URL(string: "dev.arcane.showcase://app/playground")))
        XCTAssertTrue(app.staticTexts["Ascii playground"].waitForExistence(timeout: 45), app.debugDescription)
    }

    #if targetEnvironment(simulator)
    @MainActor
    func testAttachmentInSimulator() throws {
        // The CI simulator receives a single test image before the picker opens.
        // A preexisting simulator may contain personal images. Only run this
        // scenario when the fixture has been explicitly provisioned.
        try XCTSkipUnless(ProcessInfo.processInfo.environment["ARCANE_PHOTO_FIXTURE"] == "1")
        continueAfterFailure = false
        let app = XCUIApplication()
        let device = XCUIDevice.shared
        device.orientation = .portrait
        defer { device.orientation = .portrait }
        app.launch()
        XCTAssertTrue(app.buttons["Add session"].waitForExistence(timeout: 30))
        // A Flutter scroll can still be decelerating when XCTest reports idle.
        func press(_ button: XCUIElement) {
            // Flutter exposes offscreen controls in the accessibility tree.
            // Scroll to the actual target, which may move after photo selection.
            for _ in 0..<3 {
                if button.waitForExistence(timeout: 2) && button.isHittable { break }
                if button.exists && !button.frame.isEmpty && button.frame.midY < app.frame.midY {
                    app.swipeDown(velocity: .slow)
                } else {
                    app.swipeUp(velocity: .slow)
                }
            }
            XCTAssertTrue(button.waitForExistence(timeout: 10))
            var lastFrame = CGRect.zero
            var stillSince = Date()
            let stable = NSPredicate { _, _ in
                guard button.exists && button.isHittable else {
                    stillSince = Date()
                    return false
                }
                let frame = button.frame
                if frame != lastFrame {
                    stillSince = Date()
                    lastFrame = frame
                }
                return Date().timeIntervalSince(stillSince) >= 0.8
            }
            let ready = XCTNSPredicateExpectation(predicate: stable, object: button)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 45), .completed)
            button.tap()
        }
        let choose = app.buttons["Choose image"]
        let camera = app.buttons["Take photo"]
        press(camera)
        let unavailable = app.staticTexts["This image source is unavailable on this device"]
        XCTAssertTrue(unavailable.waitForExistence(timeout: 10))
        press(choose)
        let photo = app.images.matching(NSPredicate(format: "label BEGINSWITH %@", "Photo,")).firstMatch
        // On iOS 26 the remote picker can report a visible thumbnail with
        // a hit point of (-1, -1). Tap the center of the actual picker item
        // in app coordinates. The saved pixels must still match the fixture.
        func tapPickerItem(_ item: XCUIElement) {
            XCTAssertTrue(item.waitForExistence(timeout: 45))
            let bounds = app.frame
            let rect = item.frame.intersection(bounds)
            XCTAssertFalse(rect.isEmpty)
            let offset = CGVector(dx: rect.midX - bounds.minX, dy: rect.midY - bounds.minY)
            app.coordinate(withNormalizedOffset: .zero).withOffset(offset).tap()
        }
        tapPickerItem(photo)
        let save = app.buttons["Save image"]
        XCTAssertTrue(save.waitForExistence(timeout: 20))
        press(save)
        XCTAssertTrue(app.staticTexts["Image saved"].waitForExistence(timeout: 10))
        let preview = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        preview.name = "Saved image"
        preview.lifetime = .keepAlways
        add(preview)

        press(choose)
        tapPickerItem(app.buttons["Cancel"])
        XCTAssertTrue(app.staticTexts["Image selection cancelled"].waitForExistence(timeout: 10))
        device.orientation = .landscapeLeft
        func waitForRotation(landscape: Bool) {
            let rotated = NSPredicate { _, _ in
                let frame = app.frame
                return !frame.isEmpty && (landscape ? frame.width > frame.height : frame.width < frame.height)
            }
            let ready = XCTNSPredicateExpectation(predicate: rotated, object: app)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 30), .completed)
        }
        waitForRotation(landscape: true)
        device.orientation = .portrait
        waitForRotation(landscape: false)
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertTrue(save.isEnabled)
        press(save)
        XCTAssertTrue(app.staticTexts["Image saved"].waitForExistence(timeout: 10))
    }
    #endif
}
