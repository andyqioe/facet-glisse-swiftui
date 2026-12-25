/// One color, as the screen gets it (sRGB). Each number goes from 0 to 1.

import Foundation

public struct Tint: Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    /// `hex` is a number such as 0xe9b949.
    public init(_ hex: UInt32, alpha: Double = 1) {
        red = Double(hex >> 16 & 0xff) / 255
        green = Double(hex >> 8 & 0xff) / 255
        blue = Double(hex & 0xff) / 255
        self.alpha = alpha
    }

    public func fade(_ alpha: Double) -> Tint {
        var faded = self
        faded.alpha = alpha
        return faded
    }

    /// The numbers for the GPU, as the screen gets them.
    var encoded: SIMD4<Float> {
        SIMD4(Float(red), Float(green), Float(blue), Float(alpha))
    }

    /// Red, green and blue as light. The GPU can add these numbers.
    var linear: SIMD3<Float> {
        SIMD3(_decode_srgb(red), _decode_srgb(green), _decode_srgb(blue))
    }
}

private func _decode_srgb(_ value: Double) -> Float {
    Float(value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4))
}

/// The colors of Facet: one dark room with one lamp. They come from the photo of the crystal.
extension Tint {
    /// The darker tone of the wall.
    public static let WALL_COOL = Tint(0x50483b)
    /// The lighter tone of the wall. The GPU changes slowly from one tone to the other, as on a real wall.
    public static let WALL_WARM = Tint(0x685743)
    /// The wall in full light. It is the color of the shards.
    public static let WALL_LIT = Tint(0xeceff2)
    /// Flat areas that hold text. It is darker than the wall.
    public static let WALL_DEEP = Tint(0x3b3429)
    /// The top of the plinth, before the light lands on it.
    public static let PLINTH_TOP = Tint(0x6b6457)
    public static let PLINTH_FRONT = Tint(0x5d5244)
    /// The side of the plinth that is away from the lamp.
    public static let PLINTH_SIDE = Tint(0x241a10)

    /// The tint of the glass of the controls. It keeps ivory labels easy to read above the brightest shard.
    public static let SMOKE = Tint(0x524636, alpha: 0.36)
    /// The tint of a control while you press it.
    public static let SMOKE_LIT = Tint(0x70624e, alpha: 0.4)
    /// The tint of cards, menus, sheets and dialogs, because they hold more text.
    public static let SMOKE_DEEP = Tint(0x463c2e, alpha: 0.46)
    /// The tint of clear glass, for a lens or a frame without text.
    public static let CLEAR = Tint(0xfffaf0, alpha: 0.04)
    /// Clear glass while you press it.
    static let CLEAR_LIT = Tint(0xfffaf0, alpha: 0.12)
    /// Glass on a card.
    static let LAYER = Tint(0xffffff, alpha: 0.09)
    static let LAYER_LIT = Tint(0xffffff, alpha: 0.17)
    /// The thin dark line around all glass.
    static let HAIRLINE = Tint(0x241a10, alpha: 0.36)
    /// The controls of a reader who asks for glass that is not transparent.
    static let SOLID_CONTROL = Tint(0x4a4236)
    static let SOLID_LIT = Tint(0x63594a)
    /// The empty part of a slider or a progress bar, an empty checkbox, and a switch that is off.
    public static let GROOVE = Tint(0x181008, alpha: 0.45)

    /// Text and icons on the wall and on glass. Also the selected segment.
    public static let IVORY = Tint(0xf6f1e7)
    /// Secondary text, such as notes.
    public static let IVORY_SOFT = Tint(0xded5c6)
    /// Text and marks on gold and on ivory. Do not use it on the wall.
    public static let UMBER = Tint(0x241a10)
    /// The accent: the main button, a switch that is on, and the filled part of a slider.
    public static let GOLD = Tint(0xe9b949)
    /// The fill of a button that deletes something.
    public static let EMBER = Tint(0xc4432c)
    /// Text that warns, such as the Delete item of a menu.
    public static let EMBER_SOFT = Tint(0xffb09a)
}
