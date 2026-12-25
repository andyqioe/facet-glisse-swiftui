/// Examines the rules of the light at one surface.

import Foundation
import Testing
import simd

@testable import facet

private let _FRONT = Vector(0, 0, 1)

@Suite struct VectorTests {
    @Test("A ray obeys the law of Snell", arguments: [5.0, 20, 45, 70, 85])
    func refract_ray(degrees: Double) throws {
        let sine = sin(to_radians(degrees))
        let inside = try #require(bend_ray(Vector(sine, 0, -(1 - sine * sine).squareRoot()), normal: _FRONT, ratio: 1 / 1.55))
        #expect(abs(inside.x * 1.55 - sine) < 1e-12)
        #expect(abs(simd_length(inside) - 1) < 1e-12)
    }

    @Test("Light stays inside when its angle is too flat")
    func reflect_flat_ray() {
        let limit = asin(1 / 1.55)
        let aim = { (angle: Double) in Vector(sin(angle), 0, -cos(angle)) }
        #expect(bend_ray(aim(limit + 0.01), normal: _FRONT, ratio: 1.55) == nil)
        #expect(bend_ray(aim(limit - 0.01), normal: _FRONT, ratio: 1.55) != nil)
    }

    @Test("A clear surface reflects 5 percent of straight light")
    func reflect_straight_ray() {
        let share = find_reflectance(cos_before: 1, cos_after: 1, ratio: 1 / 1.55)
        #expect(abs(share - pow(0.55 / 2.55, 2)) < 1e-12)
    }
}
