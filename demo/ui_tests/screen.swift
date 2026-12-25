/// Opens the app at one part, examines what is on the screen, and keeps pictures of it.

import XCTest

/// A check waits this long for the app. The simulator can be slow.
private let _MAX_WAIT_SECONDS = 30.0
/// The light needs less than this to get to a new place.
private let _LIGHT_SECONDS = 1.6

@MainActor
func open_part(_ name: String) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-part", name]
    app.launch()
    return app
}

/// Waits until the light stands still. The picture goes to the folder FACET_PICTURES, if there is one.
@MainActor
func save_picture(_ name: String) async throws {
    guard let folder = ProcessInfo.processInfo.environment["FACET_PICTURES"] else { return }
    try await Task.sleep(for: .seconds(_LIGHT_SECONDS))
    let picture = XCUIScreen.main.screenshot().pngRepresentation
    try picture.write(to: URL(filePath: folder).appending(path: "\(name).png"))
}

/// Each check gives the app some time to change. Typed text, for example, can arrive after the app is idle.
@MainActor
extension XCUIElement {
    func is_shown() -> Bool {
        waitForExistence(timeout: _MAX_WAIT_SECONDS)
    }

    func is_gone() -> Bool {
        waitForNonExistence(timeout: _MAX_WAIT_SECONDS)
    }

    /// The reader selected this choice.
    func is_on() -> Bool {
        _has_state(NSPredicate(format: "isSelected == true"))
    }

    /// A finger can touch the element, thus it is not outside the window.
    func is_reachable() -> Bool {
        _has_state(NSPredicate(format: "isHittable == true"))
    }

    /// VoiceOver reads this value.
    func has_value(_ text: String) -> Bool {
        _has_state(NSPredicate(format: "value == %@", text))
    }

    private func _has_state(_ state: NSPredicate) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: state, object: self)
        return XCTWaiter.wait(for: [expectation], timeout: _MAX_WAIT_SECONDS) == .completed
    }
}

@MainActor
extension XCUIElement {
    /// Taps a point on the middle line. 0 is the left end, and 1 is the right end.
    func tap(at share: Double) {
        coordinate(withNormalizedOffset: CGVector(dx: share, dy: 0.5)).tap()
    }

    /// Moves a finger sideways on the middle line. 0 is the left end, and 1 is the right end.
    func drag(from start: Double, to end: Double) {
        let finger = coordinate(withNormalizedOffset: CGVector(dx: start, dy: 0.5))
        finger.drag(to: coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.5)))
    }
}

@MainActor
extension XCUICoordinate {
    /// Holds a finger here, moves it slowly, and holds it again. The app must not think that it is a flick.
    func drag(to goal: XCUICoordinate) {
        press(forDuration: 0.2, thenDragTo: goal, withVelocity: .slow, thenHoldForDuration: 0.2)
    }
}
