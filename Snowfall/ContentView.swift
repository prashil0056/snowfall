
import SwiftUI
import AppKit
import Combine

// MARK: - Settings

@MainActor
final class SnowSettings: ObservableObject {

    static let shared = SnowSettings()

    @Published var density: Double = 140
    @Published var speed: Double = 1.0
    @Published var wind: Double = 0
}

// MARK: - Menu Bar Interface

struct ContentView: View {

    @StateObject private var settings = SnowSettings.shared
    @State private var isSnowing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack(spacing: 10) {
                Image(systemName: "snowflake")
                    .font(.system(size: 28))
                    .foregroundStyle(.cyan)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Snowfall")
                        .font(.headline)

                    Text("A little winter for your Mac")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Toggle("Enable snowfall", isOn: $isSnowing)
                .onChange(of: isSnowing) { _, enabled in
                    DesktopSnowController.shared.setSnowing(enabled)
                }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Snow density")
                    Spacer()
                    Text("\(Int(settings.density))")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Slider(
                    value: $settings.density,
                    in: 50...500,
                    step: 10
                )
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Falling speed")
                    Spacer()
                    Text(String(format: "%.1fx", settings.speed))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Slider(
                    value: $settings.speed,
                    in: 0.2...3.0
                )
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Wind")
                    Spacer()
                    Text(String(format: "%.1f", settings.wind))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Slider(
                    value: $settings.wind,
                    in: -3.0...3.0
                )
            }

            Divider()

            HStack(spacing: 8) {
                Circle()
                    .fill(isSnowing ? .green : .gray)
                    .frame(width: 8, height: 8)

                Text(isSnowing ? "Snowfall is active" : "Snowfall is paused")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button("Quit Snowfall") {
                DesktopSnowController.shared.setSnowing(false)
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 280)
    }
}

// MARK: - Desktop Window Controller

@MainActor
final class DesktopSnowController {

    static let shared = DesktopSnowController()

    private var windows: [NSWindow] = []

    private init() {}

    func setSnowing(_ enabled: Bool) {
        if enabled {
            startSnowfall()
        } else {
            stopSnowfall()
        }
    }

    private func startSnowfall() {
        guard windows.isEmpty else { return }

        for screen in NSScreen.screens {

            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )

            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.level = .floating
            window.ignoresMouseEvents = true

            window.collectionBehavior = [
                .canJoinAllSpaces,
                .fullScreenAuxiliary,
                .stationary,
                .ignoresCycle
            ]

            window.contentView = NSHostingView(
                rootView: SnowfallOverlayView(
                    settings: SnowSettings.shared,
                    screenFrame: screen.frame
                )
                .frame(
                    width: screen.frame.width,
                    height: screen.frame.height
                )
            )

            window.orderFrontRegardless()
            windows.append(window)
        }
    }

    private func stopSnowfall() {
        for window in windows {
            window.orderOut(nil)
        }

        windows.removeAll()
    }
}

// MARK: - Snowfall Renderer



struct SnowfallOverlayView: View {
    @ObservedObject var settings: SnowSettings
    let screenFrame: CGRect

    @StateObject private var simulation = SnowSimulation()

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation) { timeline in
                Canvas { context, size in

                    // Draw falling snowflakes.
                    for flake in simulation.flakes {
                        let rect = CGRect(
                            x: flake.x,
                            y: flake.y,
                            width: flake.radius * 2,
                            height: flake.radius * 2
                        )

                        context.fill(
                            Path(ellipseIn: rect),
                            with: .color(.white.opacity(flake.opacity))
                        )
                    }

                    // Draw the snow accumulated from landed flakes.
                    let heights = simulation.surfaceHeights

                    if !heights.isEmpty {
                        var snowbank = Path()

                        snowbank.move(
                            to: CGPoint(x: 0, y: size.height)
                        )

                        for index in heights.indices {
                            let x = Double(index)
                                / Double(heights.count - 1)
                                * Double(size.width)

                            let y = Double(size.height) - heights[index]

                            snowbank.addLine(
                                to: CGPoint(x: x, y: y)
                            )
                        }

                        snowbank.addLine(
                            to: CGPoint(x: size.width, y: size.height)
                        )

                        snowbank.closeSubpath()

                        context.fill(
                            snowbank,
                            with: .color(.white.opacity(0.9))
                        )
                    }
                }
                .onChange(of: timeline.date) { _, date in
                    // Convert the global mouse position into this display's coordinates.
                    let mouse = NSEvent.mouseLocation

                    let localX = mouse.x - screenFrame.minX
                    let localY = screenFrame.maxY - mouse.y

                    let cursorIsOnScreen =
                        screenFrame.contains(mouse)

                    let isLeftMouseDown = (NSEvent.pressedMouseButtons & 1) != 0

                    simulation.updateCursorPosition(
                        cursorIsOnScreen
                            ? CGPoint(x: localX, y: localY)
                            : nil,
                        isClearing: cursorIsOnScreen && isLeftMouseDown
                    )
                    let configuration = SnowConfiguration(
                        density: Int(settings.density),
                        wind: settings.wind,
                        speed: settings.speed
                    )

                    simulation.update(
                        size: geometry.size,
                        at: date,
                        configuration: configuration
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}


   
