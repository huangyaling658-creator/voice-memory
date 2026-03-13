import SwiftUI

struct WaveformView: View {
    let level: Float
    let barCount: Int

    @State private var phases: [Double] = []

    init(level: Float, barCount: Int = 20) {
        self.level = level
        self.barCount = barCount
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05)) { timeline in
            Canvas { context, size in
                let barWidth = size.width / CGFloat(barCount * 2 - 1)
                let maxHeight = size.height * 0.9
                let centerY = size.height / 2

                for i in 0..<barCount {
                    let x = CGFloat(i) * barWidth * 2
                    let phase = timeline.date.timeIntervalSinceReferenceDate * 3.0 + Double(i) * 0.4
                    let wave = (sin(phase) + 1) / 2

                    let normalizedLevel = CGFloat(max(0.05, level))
                    let height = max(barWidth, maxHeight * normalizedLevel * CGFloat(wave * 0.6 + 0.4))

                    let rect = CGRect(
                        x: x,
                        y: centerY - height / 2,
                        width: barWidth,
                        height: height
                    )

                    let distFromCenter = abs(CGFloat(i) - CGFloat(barCount) / 2) / CGFloat(barCount / 2)
                    let opacity = 1.0 - distFromCenter * 0.5

                    let gradient = Gradient(colors: [
                        Color(red: 0.4, green: 0.3, blue: 0.9).opacity(opacity),
                        Color(red: 0.6, green: 0.4, blue: 1.0).opacity(opacity)
                    ])

                    context.fill(
                        Path(roundedRect: rect, cornerRadius: barWidth / 2),
                        with: .linearGradient(
                            gradient,
                            startPoint: CGPoint(x: rect.midX, y: rect.minY),
                            endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                        )
                    )
                }
            }
        }
    }
}

struct MiniWaveformView: View {
    let progress: Double
    let barCount: Int = 30

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 1.5) {
                ForEach(0..<barCount, id: \.self) { i in
                    let seed = sin(Double(i) * 0.8 + 1.2) * 0.5 + 0.5
                    let height = geometry.size.height * CGFloat(seed * 0.7 + 0.3)
                    let isFilled = Double(i) / Double(barCount) <= progress

                    RoundedRectangle(cornerRadius: 1)
                        .fill(isFilled ?
                              Color(red: 0.4, green: 0.3, blue: 0.9) :
                              Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.2))
                        .frame(height: height)
                }
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
    }
}
