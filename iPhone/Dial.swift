import SwiftUI

struct Dial: View {
    let title: String
    let color: Color
    @Binding var value: Double
    var maximum: Double = 12
    @State private var origin: Double?
    func adjust(_ amount: Double) {
        value = min(maximum, max(0, (amount * 2).rounded() / 2))
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.system(size: 15, weight: .medium))
            ZStack {
                ForEach(0...48, id: \.self) { tick in
                    Capsule().fill(Double(tick) <= value * 48 / maximum ? color : Color.white.opacity(tick % 4 == 0 ? 0.52 : 0.2))
                        .frame(width: 2, height: tick % 4 == 0 ? 10 : 5)
                        .offset(y: -75)
                        .rotationEffect(.degrees(Double(tick) * 270 / 48 - 135))
                }
                Circle().fill(.black.opacity(0.8)).frame(width: 130, height: 130)
                    .shadow(color: .black.opacity(0.6), radius: 5, y: 5)
                Circle().fill(LinearGradient(colors: [Color(white: 0.31), Color(white: 0.16)], startPoint: .top, endPoint: .bottom))
                    .overlay(Circle().stroke(.white.opacity(0.18)))
                    .frame(width: 121, height: 121)
                Capsule().fill(color).frame(width: 4, height: 17)
                    .shadow(color: color.opacity(0.6), radius: 4)
                    .offset(y: -48).rotationEffect(.degrees(value * 270 / maximum - 135))
                Text(String(format: "%+.1f", value)).font(.system(size: 24, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Text("dB").font(.caption).foregroundStyle(.secondary).offset(y: 23)
                HStack { Text("0"); Spacer(); Text("+\(Int(maximum))") }.frame(width: 106)
                    .font(.caption).foregroundStyle(.secondary).offset(y: 70)
            }
            .frame(width: 164, height: 164)
            .contentShape(Circle())
            .highPriorityGesture(DragGesture(minimumDistance: 5).onChanged { drag in
                if origin == nil { origin = value }
                adjust((origin ?? value) + (drag.translation.width - drag.translation.height) * maximum / 144)
            }.onEnded { _ in origin = nil })
            .onTapGesture(count: 2) { value = 0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title).accessibilityValue("\(value) decibels")
            .accessibilityAdjustableAction { adjust(value + ($0 == .increment ? 0.5 : -0.5)) }
            .help("Drag up or right to boost. Double-tap to reset.")
        }
    }
}
