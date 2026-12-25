/// Goes through the pages of the app.

import UIKit
import XCTest

@MainActor
final class PageTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func test_start_page() async throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Facet"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("start")
        app.buttons["See the parts"].tap()
        XCTAssertTrue(app.staticTexts["Room"].waitForExistence(timeout: MAX_WAIT_SECONDS))
    }

    func test_glass_page() async throws {
        let app = XCUIApplication()
        app.launch()
        app.buttons["Set the glass"].firstMatch.tap()
        app.sliders["Bend"].drag(from: 0.5, to: 0.9)
        app.buttons["Cut"].tap()
        XCTAssertTrue(app.buttons["Cut"].isSelected)
        try await save_picture("glass_cut")
        app.buttons["Reset"].tap()
        XCTAssertTrue(app.buttons["Round"].isSelected)
        app.otherElements["Lens"].drag(from: 0.5, to: 0.1)
        try await save_picture("glass")
    }

    /// With large text, the page scrolls. A quick swipe that starts on a slider does not change its value.
    func test_large_text() async throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        app.buttons["Set the glass"].firstMatch.tap()
        let slider = app.sliders["Bend"]
        XCTAssertTrue(slider.waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("large_text")
        let first_value = slider.value as? String
        let first_top = slider.frame.minY
        slider.swipeUp(velocity: .fast)
        XCTAssertLessThan(slider.frame.minY, first_top)
        XCTAssertEqual(slider.value as? String, first_value)
    }

    func test_page_search() async throws {
        let app = open_part("BUTTON")
        let opener = app.buttons["Open Facet"]
        if opener.exists { opener.tap() }
        let field = app.searchFields["Find a page"]
        XCTAssertTrue(field.waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("pages")
        field.tap()
        field.typeText("sli")
        XCTAssertFalse(app.buttons["Checkbox"].exists)
        app.buttons["Slider"].tap()
        XCTAssertTrue(app.sliders["Height of the lamp"].waitForExistence(timeout: MAX_WAIT_SECONDS))
    }

    func test_part_rules() async throws {
        let app = open_part("SWITCH")
        app.buttons["How to use it"].tap()
        XCTAssertTrue(app.staticTexts["Use a checkbox when the change waits for a Save button."].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("rules")
    }

    func test_wide_window() async throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Only an iPad has a wide window.")
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = open_part("TAB_BAR")
        XCTAssertTrue(app.buttons["Close Facet"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("wide")
        app.buttons["Close Facet"].tap()
        XCTAssertTrue(app.buttons["Open Facet"].waitForExistence(timeout: MAX_WAIT_SECONDS))
    }
}
