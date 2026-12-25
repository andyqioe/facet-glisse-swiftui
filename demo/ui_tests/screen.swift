/// Opens the app at one part, and keeps pictures of the screen.

import XCTest

/// A test waits this long for the app. The simulator can be slow.
let MAX_WAIT_SECONDS = 30.0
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

extension XCUIElement {
    /// The value that VoiceOver reads. It gets some time to change.
    @MainActor
    func has_value(_ text: String) -> Bool {
        let is_equal = NSPredicate(format: "value == %@", text)
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: is_equal, object: self)], timeout: MAX_WAIT_SECONDS) == .completed
    }

    /// Taps a point on the middle line. 0 is the left end, and 1 is the right end.
    @MainActor
    func tap(at share: Double) {
        coordinate(withNormalizedOffset: CGVector(dx: share, dy: 0.5)).tap()
    }

    /// Moves a finger sideways on the middle line. 0 is the left end, and 1 is the right end.
    @MainActor
    func drag(from start: Double, to end: Double) {
        let finger = coordinate(withNormalizedOffset: CGVector(dx: start, dy: 0.5))
        finger.drag(to: coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.5)))
    }
}

extension XCUICoordinate {
    /// Holds a finger here, moves it slowly, and holds it again. The app must not think that it is a flick.
    @MainActor
    func drag(to goal: XCUICoordinate) {
        press(forDuration: 0.2, thenDragTo: goal, withVelocity: .slow, thenHoldForDuration: 0.2)
    }
}
