
import Testing
import Foundation
@testable import Snowfall

struct SnowfallTests {

    @Test func generatesRequestedParticleCount() {
        let particles = SnowEngine.particles(
            in: CGSize(width: 1920, height: 1080),
            at: Date(timeIntervalSinceReferenceDate: 100),
            configuration: SnowConfiguration(density: 150)
        )

        #expect(particles.count == 150)
    }

    @Test func particlePositionsStayInsideDisplay() {
        let size = CGSize(width: 1920, height: 1080)

        let particles = SnowEngine.particles(
            in: size,
            at: Date(timeIntervalSinceReferenceDate: 100),
            configuration: SnowConfiguration(density: 200)
        )

        for particle in particles {
            #expect(particle.x >= 0)
            #expect(particle.x < size.width)
            #expect(particle.y >= 0)
            #expect(particle.y < size.height)
        }
    }

    @Test func particleGenerationIsDeterministic() {
        let date = Date(timeIntervalSinceReferenceDate: 500)

        let first = SnowEngine.particles(
            in: CGSize(width: 1000, height: 800),
            at: date,
            configuration: SnowConfiguration()
        )

        let second = SnowEngine.particles(
            in: CGSize(width: 1000, height: 800),
            at: date,
            configuration: SnowConfiguration()
        )

        #expect(first.count == second.count)

        for index in first.indices {
            #expect(first[index].x == second[index].x)
            #expect(first[index].y == second[index].y)
        }
    }

    @Test func zeroDensityProducesNoParticles() {
        let particles = SnowEngine.particles(
            in: CGSize(width: 1000, height: 800),
            at: Date(),
            configuration: SnowConfiguration(density: 0)
        )

        #expect(particles.isEmpty)
    }
}

@Test func snowAccumulationIncreasesOverTime() {
    let early = SnowAccumulationEngine.depth(
        elapsed: 5,
        normalizedX: 0.5,
        intensity: 1
    )

    let later = SnowAccumulationEngine.depth(
        elapsed: 15,
        normalizedX: 0.5,
        intensity: 1
    )

    #expect(later > early)
}

@Test func snowAccumulationHasMaximumDepth() {
    let depth = SnowAccumulationEngine.depth(
        elapsed: 1000,
        normalizedX: 0.5,
        intensity: 2
    )

    #expect(depth <= 55)
}

@Test func zeroIntensityProducesNoAccumulation() {
    let depth = SnowAccumulationEngine.depth(
        elapsed: 100,
        normalizedX: 0.5,
        intensity: 0
    )

    #expect(depth == 0)
}
