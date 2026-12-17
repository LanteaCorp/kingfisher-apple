import SwiftUI

/// The brand splash (mark drops in, bars stack, the wordmark slides out from
/// behind), played in full on every launch over the app as it loads. Drawn
/// with a SwiftUI `Canvas` from the baked keyframes in `StartupSplashAnimation`.
struct StartupSplashView: View {
    private static let displayDuration: Duration = .seconds(4)

    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate: Date?

    var body: some View {
        ZStack {
            Color.siloBackground.ignoresSafeArea()

            GeometryReader { proxy in
                let size = surfaceSize(in: proxy.size)
                TimelineView(.animation(paused: reduceMotion)) { context in
                    StartupSplashCanvas(frame: frame(at: context.date))
                }
                .frame(width: size.width, height: size.height)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            .ignoresSafeArea()
        }
        .accessibilityLabel(.shellSplashLoading)
        .task {
            startDate = Date()
            try? await Task.sleep(for: reduceMotion ? .seconds(1) : Self.displayDuration)
            guard !Task.isCancelled else { return }
            onFinished()
        }
    }

    /// Same footprint as the original 16:9 splash video on each platform.
    private func surfaceSize(in container: CGSize) -> CGSize {
        let width: CGFloat
        #if os(tvOS)
        width = min(container.width * 0.25, 440)
        #elseif os(iOS)
        width = min(container.width * 0.6, 320)
        #else
        width = container.width
        #endif
        let aspect = StartupSplashAnimation.compositionSize.height
            / StartupSplashAnimation.compositionSize.width
        return CGSize(width: width, height: width * aspect)
    }

    private func frame(at date: Date) -> Double {
        let last = Double(StartupSplashAnimation.frameCount - 1)
        if reduceMotion { return last }
        guard let startDate else { return 0 }
        let elapsed = date.timeIntervalSince(startDate)
        return min(max(elapsed * StartupSplashAnimation.framesPerSecond, 0), last)
    }
}

private struct StartupSplashCanvas: View {
    let frame: Double

    private static let bird = path(StartupSplashAnimation.bird)
    private static let wordmark = path(StartupSplashAnimation.wordmark)

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let scale = size.width / StartupSplashAnimation.compositionSize.width
            context.scaleBy(x: scale, y: scale)
            let time = frame / StartupSplashAnimation.framesPerSecond

            let progress = Self.drawProgress(at: time)
            if progress > 0 {
                context.stroke(
                    Self.bird.trimmedPath(from: 0, to: progress),
                    with: .color(.white),
                    style: StrokeStyle(lineWidth: StartupSplashAnimation.strokeWidth, lineCap: .round, lineJoin: .round)
                )
            }

            let opacity = Self.wordmarkOpacity(at: time)
            if opacity > 0 {
                context.fill(Self.wordmark, with: .color(.white.opacity(opacity)))
            }
        }
    }

    private static func drawProgress(at time: Double) -> Double {
        let span = StartupSplashAnimation.drawEnd - StartupSplashAnimation.drawStart
        let progress = min(max((time - StartupSplashAnimation.drawStart) / span, 0), 1)
        let ease = StartupSplashAnimation.easeFraction
        let speed = 1 / (1 - ease)
        if progress < ease { return speed * progress * progress / (2 * ease) }
        if progress > 1 - ease { return 1 - speed * (1 - progress) * (1 - progress) / (2 * ease) }
        return speed * (progress - ease / 2)
    }

    private static func wordmarkOpacity(at time: Double) -> Double {
        let span = StartupSplashAnimation.wordmarkFadeEnd - StartupSplashAnimation.wordmarkFadeStart
        let progress = min(max((time - StartupSplashAnimation.wordmarkFadeStart) / span, 0), 1)
        return progress * progress * (3 - 2 * progress)
    }

    private static func path(_ data: [Double]) -> Path {
        var path = Path()
        var index = 0
        while index < data.count {
            switch data[index] {
            case 0:
                path.move(to: CGPoint(x: data[index + 1], y: data[index + 2]))
                index += 3
            case 1:
                path.addLine(to: CGPoint(x: data[index + 1], y: data[index + 2]))
                index += 3
            case 2:
                path.addCurve(
                    to: CGPoint(x: data[index + 5], y: data[index + 6]),
                    control1: CGPoint(x: data[index + 1], y: data[index + 2]),
                    control2: CGPoint(x: data[index + 3], y: data[index + 4])
                )
                index += 7
            default:
                path.closeSubpath()
                index += 1
            }
        }
        return path
    }
}

extension EnvironmentValues {
    /// True while the startup splash covers the app being built underneath it.
    @Entry var isStartupSplashVisible = false
}
