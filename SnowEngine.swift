
import Foundation

struct SnowConfiguration {
    var density: Int = 140
    var wind: Double = 0
    var speed: Double = 1
}

struct SnowParticle {
    let id: Int
    let x: Double
    let y: Double
    let radius: Double
    let opacity: Double
}

enum SnowEngine {

    static func particles(
        in size: CGSize,
        at date: Date,
        configuration: SnowConfiguration
    ) -> [SnowParticle] {

        guard size.width > 0, size.height > 0 else {
            return []
        }

        let count = max(0, min(configuration.density, 2000))
        let time = date.timeIntervalSinceReferenceDate
            .truncatingRemainder(dividingBy: 10_000)

        return (0..<count).map { index in
            let seed = Double(index)

            let baseX = random(seed, salt: 1) * size.width
            let baseY = random(seed, salt: 2) * size.height

            let radius = 1.0 + random(seed, salt: 3) * 2.5
            let fallSpeed = (20 + random(seed, salt: 4) * 45)
                * max(0.1, configuration.speed)

            let phase = random(seed, salt: 5) * 2 * Double.pi

            let drift = sin(time * 0.7 + phase) * 24
            let windMovement = configuration.wind * time * 12

            let x = positiveModulo(
                baseX + drift + windMovement,
                size.width
            )

            let y = positiveModulo(
                baseY + time * fallSpeed,
                size.height
            )

            let opacity = 0.45 + random(seed, salt: 6) * 0.5

            return SnowParticle(
                id: index,
                x: x,
                y: y,
                radius: radius,
                opacity: opacity
            )
        }
    }

    private static func random(_ seed: Double, salt: Double) -> Double {
        let value = sin(seed * 127.1 + salt * 311.7) * 43_758.5453
        return value - floor(value)
    }

    private static func positiveModulo(
        _ value: Double,
        _ divisor: Double
    ) -> Double {
        let remainder = value.truncatingRemainder(dividingBy: divisor)
        return remainder >= 0 ? remainder : remainder + divisor
    }
}
