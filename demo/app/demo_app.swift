/// Shows each part of Facet in one room.

import SwiftUI

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup {
            DemoView(page: _read_page())
        }
    }
}

/// The tests open one part with a launch argument, such as `-part SWITCH`.
private func _read_page() -> Page {
    guard let name = UserDefaults.standard.string(forKey: "part") else { return .START }
    guard let part = Part(rawValue: name) else { fatalError("Unknown part: \(name)") }
    return .PART(part)
}
