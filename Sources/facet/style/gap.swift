/// The spaces between parts, in points. Glass needs free wall around it. Without the wall, there is no light to bend.

public enum Gap {
    /// Between the parts of one group.
    public static let TIGHT = 8.0
    /// Between two controls in a line.
    public static let LINE = 12.0
    /// Between two rows, and the padding of a card.
    public static let PART = 20.0
    /// Between groups.
    public static let GROUP = 32.0
}
