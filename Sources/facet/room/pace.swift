/// Watches the time that the GPU needs. A slow GPU gets fewer pixels while something moves.
struct Pace {
    /// Share of the full resolution. A still picture always gets all of its pixels.
    private(set) var quality = 1.0
    private var _slow_frames = 0

    /// At 60 frames per second, the GPU has 16 ms for each frame. It needs some of them for the other views.
    private static let _SLOW_MS = 13.0
    private static let _PATIENCE = 5
    private static let _STEP = 0.75
    private static let _MIN_QUALITY = 0.5

    mutating func note_frame(gpu_ms: Double) {
        _slow_frames = gpu_ms > Self._SLOW_MS ? _slow_frames + 1 : 0
        guard _slow_frames >= Self._PATIENCE else { return }
        _slow_frames = 0
        quality = max(quality * Self._STEP, Self._MIN_QUALITY)
    }
}
