import SwiftUI

struct JoystickView: View {
    let title: String
    let isLeftThrottleStick: Bool
    var onChange: (Double, Double) -> Void // x: -1..+1, y: -1..+1 (up = +1)

    @State private var knobOffset: CGSize = .zero
    @State private var throttleOffsetY: CGFloat = 0
    @State private var initialized = false

    private let outerRadius: CGFloat = 118
    private let knobRadius: CGFloat = 38

    var body: some View {
        let maxR = outerRadius - knobRadius
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.08, green: 0.14, blue: 0.24).opacity(0.88))
                    .frame(width: outerRadius * 2, height: outerRadius * 2)
                    .overlay(
                        Circle()
                            .stroke(Color.cyan.opacity(0.45), lineWidth: 2.5)
                    )
                    .shadow(color: .black.opacity(0.6), radius: 10)

                // 十字準星參考線
                Path { p in
                    p.move(to: CGPoint(x: outerRadius, y: 14))
                    p.addLine(to: CGPoint(x: outerRadius, y: outerRadius * 2 - 14))
                    p.move(to: CGPoint(x: 14, y: outerRadius))
                    p.addLine(to: CGPoint(x: outerRadius * 2 - 14, y: outerRadius))
                }
                .stroke(Color.white.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .frame(width: outerRadius * 2, height: outerRadius * 2)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.cyan, Color(red: 0.02, green: 0.45, blue: 0.85)],
                            center: .center,
                            startRadius: 4,
                            endRadius: knobRadius
                        )
                    )
                    .frame(width: knobRadius * 2, height: knobRadius * 2)
                    .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1.5))
                    .shadow(color: Color.cyan.opacity(0.4), radius: 8)
                    .offset(knobOffset)
            }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let dx = value.location.x - outerRadius
                        let dy = value.location.y - outerRadius
                        let dist = sqrt(dx * dx + dy * dy)
                        let clampedDist = min(dist, maxR)
                        let angle = atan2(dy, dx)
                        let cx = dist > 0 ? cos(angle) * clampedDist : 0
                        let cy = dist > 0 ? sin(angle) * clampedDist : 0

                        knobOffset = CGSize(width: cx, height: cy)
                        if isLeftThrottleStick {
                            throttleOffsetY = cy
                        }
                        onChange(Double(cx / maxR), Double(-cy / maxR))
                    }
                    .onEnded { _ in
                        if isLeftThrottleStick {
                            // 左手油門不回彈，僅方向舵 X 軸回中
                            knobOffset = CGSize(width: 0, height: throttleOffsetY)
                            onChange(0.0, Double(-throttleOffsetY / maxR))
                        } else {
                            withAnimation(.easeOut(duration: 0.12)) {
                                knobOffset = .zero
                            }
                            onChange(0.0, 0.0)
                        }
                    }
            )
            .onAppear {
                if isLeftThrottleStick && !initialized {
                    initialized = true
                    throttleOffsetY = maxR
                    knobOffset = CGSize(width: 0, height: maxR)
                    onChange(0.0, -1.0)
                }
            }

            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(Color(red: 0.72, green: 0.84, blue: 0.96))
        }
    }
}
