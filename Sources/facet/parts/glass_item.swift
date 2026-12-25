/// One item of a control that selects: its value, its label and its icon.

import SwiftUI

public struct GlassItem<Value: Hashable>: Identifiable {
    public let value: Value
    public let label: String
    public let icon: Image?

    public init(_ label: String, value: Value, icon: Image? = nil) {
        self.label = label
        self.value = value
        self.icon = icon
    }

    public var id: Value {
        value
    }
}
