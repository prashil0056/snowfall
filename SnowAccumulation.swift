
import Foundation

enum SnowAccumulationEngine {
    static func depth(
        elapsed: Double,
        normalizedX: Double,
        intensity: Double,
        maxDepth: Double = 55
    ) -> Double {
        guard elapsed > 0, intensity > 0, maxDepth > 0 else {
            return 0
        }

        let x = min(1, max(0, normalizedX))
        let time = max(0, elapsed)

        let broadWave = sin(x * Double.pi * 3 + time * 0.025) * 5
        let smallWave = sin(x * Double.pi * 11 + time * 0.04) * 2
        let fineWave = sin(x * Double.pi * 23) * 0.8

        let variation = max(
            0.25,
            1.0 + (broadWave + smallWave + fineWave) / 10
        )

        let growthRate = 1.2 * min(intensity, 2.0)

        return min(
            maxDepth,
            time * growthRate * variation
        )
    }
}
