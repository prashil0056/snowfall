
import SwiftUI
import Combine

struct SettledSnowflake: Identifiable {
    let id = UUID()
    var x: Double
    var y: Double
    let radius: Double
    let opacity: Double
    let fallSpeed: Double
    let driftPhase: Double
    var hasBounced = false
    var bounceVelocity: Double = 0
}

@MainActor
final class SnowSimulation: ObservableObject {
    @Published private(set) var flakes: [SettledSnowflake] = []
    @Published private(set) var surfaceHeights: [Double] =
        Array(repeating: 0, count: 100)

    private var previousTime: TimeInterval?
    private var cursorPosition: CGPoint?
    private var isClearingSnow = false
    private var previousCursorPosition: CGPoint?
    private var cursorVelocity: Double = 0
    private let bounceProbability = 0.12
    private let bounceStrength = 0.35
    private let clearingBrushRadius = 65.0
    private let snowDisplacementStrength = 0.75
    private let snowSlideThreshold = 3.0
    private let snowSlideStrength = 0.08
    
    func updateCursorPosition(
        _ position: CGPoint?,
        isClearing: Bool = false
    ) {
        if let current = position,
           let previous = previousCursorPosition {

            let dx = current.x - previous.x
            let dy = current.y - previous.y

            cursorVelocity = min(
                sqrt(dx * dx + dy * dy),
                1500
            )
        } else {
            cursorVelocity = 0
        }

        previousCursorPosition = position
        cursorPosition = position
        isClearingSnow = isClearing
    }

    func update(
        size: CGSize,
        at date: Date,
        configuration: SnowConfiguration
    ) {
        guard size.width > 0, size.height > 0 else { return }
        
        let now = date.timeIntervalSinceReferenceDate
        let deltaTime = min(
            max(now - (previousTime ?? now - 1.0 / 60.0), 0),
            0.05
        )
        previousTime = now
        // Clear accumulated snow while the mouse button is held.
        // Push cleared snow sideways instead of simply deleting it.
        if isClearingSnow, let cursor = cursorPosition {
            let brushStrength = 100.0 * deltaTime
            
            for index in surfaceHeights.indices {
                let columnX = (
                    Double(index) / Double(surfaceHeights.count - 1)
                ) * Double(size.width)
                
                let distance = abs(columnX - Double(cursor.x))
                
                if distance < clearingBrushRadius {
                    let strength = 1.0 - distance / clearingBrushRadius
                    let removedSnow = min(
                        surfaceHeights[index],
                        brushStrength * strength
                    )
                    
                    surfaceHeights[index] -= removedSnow
                    
                    let direction = columnX < Double(cursor.x) ? -1.0 : 1.0
                    let movementFactor = min(cursorVelocity / 800.0, 1.0)
                    let displacementDistance = clearingBrushRadius * (
                        1.0 + movementFactor * 2.0
                    )
                    
                    let targetX = columnX + direction * displacementDistance
                    let targetIndex = Int(
                        targetX / Double(size.width)
                        * Double(surfaceHeights.count - 1)
                    )
                    
                    if surfaceHeights.indices.contains(targetIndex) {
                        surfaceHeights[targetIndex] = min(
                            Double(size.height) * 0.25,
                            surfaceHeights[targetIndex]
                            + removedSnow * snowDisplacementStrength * (
                                1.0 + min(cursorVelocity / 800.0, 1.0) * 0.5
                            )
                        )
                    }
                }
            }
        }
        // Gradually compress accumulated snow over time.
        let settlingRate = 0.015
        let settlingFactor = max(0, 1.0 - settlingRate * deltaTime)
        
        for index in surfaceHeights.indices {
            surfaceHeights[index] *= settlingFactor
        }
        // Let snow slide from higher columns toward lower neighbors.
        let previousHeights = surfaceHeights
        
        for index in 1..<(surfaceHeights.count - 1) {
            let leftHeight = previousHeights[index - 1]
            let currentHeight = previousHeights[index]
            let rightHeight = previousHeights[index + 1]
            
            let leftDifference = currentHeight - leftHeight
            let rightDifference = currentHeight - rightHeight
            
            if leftDifference > snowSlideThreshold {
                let leftCapacity = max(
                    0,
                    Double(size.height) * 0.25 - surfaceHeights[index - 1]
                )
                
                let transfer = min(
                    surfaceHeights[index],
                    min(
                        leftDifference * snowSlideStrength * deltaTime * 60,
                        leftCapacity
                    )
                )
                
                surfaceHeights[index] -= transfer
                surfaceHeights[index - 1] += transfer
            }
            
            if rightDifference > snowSlideThreshold {
                let rightCapacity = max(
                    0,
                    Double(size.height) * 0.25 - surfaceHeights[index + 1]
                )
                
                let transfer = min(
                    surfaceHeights[index],
                    min(
                        rightDifference * snowSlideStrength * deltaTime * 60,
                        rightCapacity
                    )
                )
                
                surfaceHeights[index] -= transfer
                surfaceHeights[index + 1] += transfer
            }
        }
    

        let width = Double(size.width)
        let height = Double(size.height)
        let targetCount = max(0, min(configuration.density, 2000))

        // Maintain the requested number of falling flakes.
        let missing = max(0, targetCount - flakes.count)

        for _ in 0..<missing {
            flakes.append(
                SettledSnowflake(
                    x: Double.random(in: 0..<width),
                    y: Double.random(in: -height..<0),
                    radius: Double.random(in: 1.0...3.0),
                    opacity: Double.random(in: 0.45...0.95),
                    fallSpeed: Double.random(in: 35...85)
                        * max(0.1, configuration.speed),
                    driftPhase: Double.random(in: 0...(2 * Double.pi))
                    
                )
            )
        }
    
        var activeFlakes: [SettledSnowflake] = []
        activeFlakes.reserveCapacity(flakes.count)

        for var flake in flakes {
            flake.x += (
                configuration.wind * 30
                + sin(now * 0.8 + flake.driftPhase) * 8
            ) * deltaTime
            
            // Move normally or apply bounce physics.
            if flake.hasBounced {
                flake.bounceVelocity -= 180 * deltaTime
                flake.y -= flake.bounceVelocity * deltaTime
            } else {
                flake.y += flake.fallSpeed * deltaTime
            }
            // Gently push snowflakes away from the cursor.
            if let cursor = cursorPosition {
                let dx = flake.x - Double(cursor.x)
                let dy = flake.y - Double(cursor.y)

                let distance = sqrt(dx * dx + dy * dy)
                let interactionRadius = 90.0

                if distance > 0 && distance < interactionRadius {
                    let strength = (interactionRadius - distance)
                        / interactionRadius

                    flake.x += dx / distance * strength * 100 * deltaTime
                    flake.y += dy / distance * strength * 100 * deltaTime
                }
            }
            
            // Wrap flakes horizontally when wind moves them off-screen.
            if flake.x < 0 {
                flake.x += width
            } else if flake.x >= width {
                flake.x -= width
            }
            
            let column = min(
                surfaceHeights.count - 1,
                max(0, Int(flake.x / width * Double(surfaceHeights.count)))
            )
            
            let surfaceY = height - surfaceHeights[column]
            
            if flake.y + flake.radius >= surfaceY {
                // Occasionally bounce a snowflake on its first impact.
                if !flake.hasBounced && Double.random(in: 0...1) < bounceProbability {
                    flake.hasBounced = true
                    flake.bounceVelocity = bounceStrength * flake.fallSpeed
                    flake.y = surfaceY - flake.radius
                    activeFlakes.append(flake)
                    continue
                }
                // The flake has landed. Create a small natural snow mound.
                let windStrength = min(abs(configuration.wind), 3.0)

                let deposit = flake.radius * (
                    1.4 + windStrength * 0.15
                )
                
                let weights: [Double] = [
                    0.08, 0.22, 0.55, 1.0, 0.55, 0.22, 0.08
                ]
                
                let windDrift = Int(
                    (configuration.wind / 3.0) * 2.0
                )

                for offset in -3...3 {
                    let neighbor = column + offset + windDrift
                    
                    guard surfaceHeights.indices.contains(neighbor) else {
                        continue
                    }
                    
                    let weight = weights[offset + 3]
                    let maxSnowDepth = height * 0.25
                    
                    surfaceHeights[neighbor] = min(
                        maxSnowDepth,
                        surfaceHeights[neighbor] + deposit * weight
                    )
                }
            } else {
                activeFlakes.append(flake)
            }
        }

        flakes = activeFlakes
    }
}
            
