/// Uses each part as a reader does, and examines what changes.

import XCTest

@MainActor
final class PartTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    // MARK: - Surfaces

    /// The glass stops the finger. The wall does not.
    func test_drag() async throws {
        let app = open_part("STEPPER")
        app.staticTexts["Turn: 20°"].drag(from: 0.1, to: 0.9)
        XCTAssertTrue(app.staticTexts["Turn: 20°"].exists)
        app.drag(from: 0.2, to: 0.6)
        XCTAssertTrue(app.staticTexts["Turn: 20°"].waitForNonExistence(timeout: MAX_WAIT_SECONDS))
    }

    func test_room() async throws {
        let app = open_part("ROOM")
        app.buttons["Evening"].tap()
        XCTAssertTrue(app.buttons["Evening"].isSelected)
        try await save_picture("room")
    }

    func test_card() async throws {
        let app = open_part("CARD")
        XCTAssertTrue(app.staticTexts["For long text. It has more frost."].exists)
        try await save_picture("card")
    }

    func test_scroll_area() async throws {
        let app = open_part("SCROLL_AREA")
        XCTAssertFalse(app.staticTexts["Night"].isHittable)
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertTrue(app.staticTexts["Night"].isHittable)
        try await save_picture("scroll_area")
    }

    // MARK: - Actions

    func test_button() async throws {
        let app = open_part("BUTTON")
        app.buttons["Turn the crystal"].tap()
        try await save_picture("button")
    }

    func test_menu() async throws {
        let app = open_part("MENU")
        app.buttons["Crystal"].tap()
        XCTAssertTrue(app.buttons["Turn right"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("menu")
        app.buttons["Turn right"].tap()
        XCTAssertTrue(app.buttons["Turn right"].waitForNonExistence(timeout: MAX_WAIT_SECONDS))
    }

    func test_context_menu() async throws {
        let app = open_part("CONTEXT_MENU")
        app.staticTexts["Press and hold here"].press(forDuration: 1)
        XCTAssertTrue(app.buttons["Reset"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("context_menu")
        app.buttons["Close Crystal"].tap()
        XCTAssertTrue(app.buttons["Reset"].waitForNonExistence(timeout: MAX_WAIT_SECONDS))
    }

    func test_toolbar() async throws {
        let app = open_part("TOOLBAR")
        app.buttons["Turn right"].tap()
        XCTAssertTrue(app.staticTexts["Crystal, 125°"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        app.buttons["Evening"].tap()
        XCTAssertTrue(app.buttons["Evening"].isSelected)
        try await save_picture("toolbar")
    }

    // MARK: - Choices

    func test_switch() async throws {
        let app = open_part("SWITCH")
        let fringes = app.switches["Colored fringes"]
        XCTAssertTrue(fringes.has_value("1"))
        try await save_picture("switch")
        fringes.tap(at: 0.05)
        XCTAssertTrue(fringes.has_value("0"))
        fringes.tap(at: 0.92)
        XCTAssertTrue(fringes.has_value("1"))
        fringes.drag(from: 0.95, to: 0.8)
        XCTAssertTrue(fringes.has_value("0"))
    }

    func test_checkbox() async throws {
        let app = open_part("CHECKBOX")
        XCTAssertTrue(app.switches["All light"].has_value("Mixed"))
        try await save_picture("checkbox")
        app.switches["Colored fringes"].tap()
        XCTAssertTrue(app.switches["All light"].has_value("On"))
    }

    func test_radio_group() async throws {
        let app = open_part("RADIO_GROUP")
        app.buttons["Large crystal"].tap()
        XCTAssertTrue(app.buttons["Large crystal"].isSelected)
        XCTAssertFalse(app.buttons["Medium crystal"].isSelected)
        try await save_picture("radio_group")
    }

    func test_segmented_control() async throws {
        let app = open_part("SEGMENTED_CONTROL")
        try await save_picture("segmented_control")
        app.buttons["Noon"].tap()
        XCTAssertTrue(app.buttons["Noon"].isSelected)
        app.buttons["Noon"].drag(from: 0.5, to: -0.5)
        XCTAssertTrue(app.buttons["Morning"].isSelected)
    }

    func test_select() async throws {
        let app = open_part("SELECT")
        let select = app.buttons["Side of the crystal"]
        XCTAssertTrue(select.has_value("Back"))
        select.tap()
        XCTAssertTrue(app.buttons["Left side"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("select")
        app.buttons["Left side"].tap()
        XCTAssertTrue(select.has_value("Left side"))
    }

    func test_combobox() async throws {
        let app = open_part("COMBOBOX")
        let field = app.textFields["Choose a city"]
        XCTAssertTrue(field.has_value("Oslo"))
        field.tap()
        field.typeText("to")
        XCTAssertTrue(app.buttons["Tokyo"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        XCTAssertFalse(app.buttons["Paris"].exists)
        try await save_picture("combobox")
        app.buttons["Tokyo"].tap()
        XCTAssertTrue(field.has_value("Tokyo"))
    }

    // MARK: - Values

    func test_slider() async throws {
        let app = open_part("SLIDER")
        let slider = app.sliders["Height of the lamp"]
        XCTAssertEqual(slider.frame.height, 44, accuracy: 1)
        slider.drag(from: 0.28, to: 0.7)
        let near_angles = ["32°", "33°", "34°"]
        XCTAssertTrue(near_angles.contains { app.staticTexts[$0].exists })
        try await save_picture("slider")
    }

    func test_stepper() async throws {
        let app = open_part("STEPPER")
        app.steppers["Turn of the crystal"].tap(at: 0.75)
        XCTAssertTrue(app.staticTexts["Turn: 40°"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("stepper")
    }

    func test_input() async throws {
        let app = open_part("INPUT")
        let name = app.textFields["Name of the scene"]
        name.tap()
        name.typeText("Winter light")
        XCTAssertTrue(name.has_value("Winter light"))
        try await save_picture("input")
        app.buttons["Clear Name of the scene"].tap()
        XCTAssertFalse(app.buttons["Clear Name of the scene"].exists)
    }

    func test_search_field() async throws {
        let app = open_part("SEARCH_FIELD")
        let field = app.searchFields["Find a facet"]
        field.tap()
        field.typeText("facet")
        XCTAssertTrue(app.staticTexts["Star facet, Main facet"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("search_field")
    }

    // MARK: - Navigation

    func test_tab_bar() async throws {
        let app = open_part("TAB_BAR")
        app.buttons["Shards"].tap()
        XCTAssertTrue(app.buttons["Shards"].isSelected)
        try await save_picture("tab_bar")
    }

    func test_sidebar() async throws {
        let app = open_part("SIDEBAR")
        app.buttons["Show the sides"].tap()
        XCTAssertTrue(app.buttons["Left side"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("sidebar")
        app.buttons["Left side"].tap()
    }

    // MARK: - Overlays

    /// A tap on the glass beside the title does not close the dialog.
    func test_dialog() async throws {
        let app = open_part("DIALOG")
        app.buttons["Turn off the lamp…"].tap()
        XCTAssertTrue(app.buttons["Turn off"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("dialog")
        app.staticTexts["Turn off the lamp?"].tap(at: 1.2)
        app.buttons["Turn off"].tap()
        XCTAssertTrue(app.buttons["Turn on the lamp"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("lamp_off")
    }

    func test_modal() async throws {
        let app = open_part("MODAL")
        app.buttons["New scene…"].tap()
        XCTAssertTrue(app.switches["Share the scene"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("modal")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.switches["Share the scene"].waitForNonExistence(timeout: MAX_WAIT_SECONDS))
    }

    func test_sheet() async throws {
        let app = open_part("SHEET")
        app.buttons["Set the light…"].tap()
        XCTAssertTrue(app.switches["Lamp"].waitForExistence(timeout: MAX_WAIT_SECONDS))
        try await save_picture("sheet")
        let slider = app.sliders["Turn of the crystal"]
        let first_value = slider.value as? String
        slider.drag(from: 0.25, to: 0.5)
        XCTAssertNotEqual(slider.value as? String, first_value)
        let title = app.staticTexts["Light"]
        let finger = title.coordinate(withNormalizedOffset: .zero)
        finger.drag(to: finger.withOffset(CGVector(dx: 0, dy: 30)))
        XCTAssertTrue(app.switches["Lamp"].exists)
        title.swipeDown(velocity: .fast)
        XCTAssertTrue(app.switches["Lamp"].waitForNonExistence(timeout: MAX_WAIT_SECONDS))
    }

    // MARK: - Status

    func test_progress() async throws {
        let app = open_part("PROGRESS")
        XCTAssertTrue(app.staticTexts["18 of 23 facets are cut"].exists)
        try await save_picture("progress")
    }

    func test_spinner() async throws {
        let app = open_part("SPINNER")
        XCTAssertTrue(app.staticTexts["The next scene opens"].exists)
        try await save_picture("spinner")
    }
}
