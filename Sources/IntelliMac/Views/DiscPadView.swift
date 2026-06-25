import SwiftUI

/// Displays the 16-direction circular disc pad.
///
/// Click and drag on the disc to set direction. Release to center.
/// The disc shows a direction indicator when active.
struct DiscPadView: View {
    let state: ControllerState
    let onDirectionChange: (DiscDirection?) -> Void

    private let discRadius: CGFloat = 45

    var body: some View {
        ZStack {
            // Outer ring
            Circle()
                .stroke(Color.gray.opacity(0.5), lineWidth: 2)
                .frame(width: discRadius * 2, height: discRadius * 2)

            // Disc surface
            Circle()
                .fill(Color(nsColor: .controlBackgroundColor))
                .frame(width: discRadius * 2 - 4, height: discRadius * 2 - 4)

            // Direction indicator
            if let dir = state.discDirection {
                DirectionIndicator(direction: dir, radius: discRadius - 8)
            }

            // Center dot
            Circle()
                .fill(state.discDirection == nil ? Color.gray.opacity(0.3) : Color.accentColor.opacity(0.3))
                .frame(width: 12, height: 12)

            // Cardinal direction labels
            DirectionLabels(radius: discRadius + 10)
        }
        .frame(width: discRadius * 2 + 24, height: discRadius * 2 + 24)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let center = CGPoint(x: discRadius + 12, y: discRadius + 12)
                    let dx = value.location.x - center.x
                    let dy = value.location.y - center.y
                    let distance = sqrt(dx * dx + dy * dy)

                    // Dead zone in center
                    if distance < 8 {
                        onDirectionChange(nil)
                        return
                    }

                    // Calculate angle: atan2 gives angle from positive X axis
                    // Convert to compass: 0° = North (up), clockwise
                    let radians = atan2(dx, -dy) // Note: -dy because screen Y is inverted
                    var degrees = radians * 180 / .pi
                    if degrees < 0 { degrees += 360 }

                    let direction = DiscDirection.from(angle: degrees)
                    onDirectionChange(direction)
                }
                .onEnded { _ in
                    onDirectionChange(nil)
                }
        )
    }
}

/// Shows a wedge/line indicating the active direction.
struct DirectionIndicator: View {
    let direction: DiscDirection
    let radius: CGFloat

    var body: some View {
        let ordered: [DiscDirection] = [.n, .nne, .ne, .ene, .e, .ese, .se, .sse,
                                         .s, .ssw, .sw, .wsw, .w, .wnw, .nw, .nnw]
        let index = ordered.firstIndex(of: direction) ?? 0
        // Angle: 0 = North (up), clockwise
        let angleDeg = Double(index) * 22.5
        let angleRad = angleDeg * .pi / 180

        Path { path in
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(
                x: sin(angleRad) * Double(radius),
                y: -cos(angleRad) * Double(radius)
            ))
        }
        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        .frame(width: 1, height: 1)
    }
}

/// Cardinal direction labels around the disc.
struct DirectionLabels: View {
    let radius: CGFloat

    var body: some View {
        ZStack {
            label("N", angle: 0)
            label("E", angle: 90)
            label("S", angle: 180)
            label("W", angle: 270)
        }
    }

    private func label(_ text: String, angle: Double) -> some View {
        let rad = angle * .pi / 180
        return Text(text)
            .font(.system(size: 9, weight: .medium))
            .foregroundColor(.secondary)
            .offset(
                x: sin(rad) * radius,
                y: -cos(rad) * radius
            )
    }
}
