import SwiftUI

struct CustomPieChart: View {
    
    struct SliceData: Identifiable {
        let id = UUID()
        let label: String
        let value: Double
    }
    
    let data: [SliceData]
    
    @State private var animateChart = false
    @State private var selectedSlice: UUID? = nil
    
    // Professional color palette
    private let colors: [Color] = [
        Color(red: 0.25, green: 0.47, blue: 0.85), // Blue
        Color(red: 0.98, green: 0.40, blue: 0.35), // Red
        Color(red: 0.98, green: 0.75, blue: 0.18), // Yellow/Orange
        Color(red: 0.32, green: 0.78, blue: 0.46), // Green
        Color(red: 0.60, green: 0.36, blue: 0.80)  // Purple
    ]
    
    var total: Double {
        data.reduce(0) { $0 + $1.value }
    }
    
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size / 2
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let slices = computeSlices(center: center, radius: radius)
            
            ZStack {
                // MARK: PIE SLICES
                ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                    PieSliceShape(startAngle: slice.startAngle,
                                  endAngle: slice.endAngle)
                        .fill(colors[index % colors.count])
                        .shadow(color: Color.black.opacity(0.08), radius: 3, x: 0, y: 2)
                        .scaleEffect(selectedSlice == slice.id ? 1.05 : 1)
                        .animation(.easeOut(duration: 0.25), value: selectedSlice)
                        .onTapGesture {
                            withAnimation {
                                selectedSlice = slice.id
                            }
                        }
                }
                
                // Inner white circle (donut style)
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.55, height: size * 0.55)
                    .shadow(color: Color.black.opacity(0.05), radius: 4)
                
                // MARK: CENTER VALUE
                VStack(spacing: 2) {
                    Text("\(Int(total))")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(.primary)
                    Text("Days")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                // MARK: PERCENT LABELS ON SLICES
                ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                    if slice.value > 0 {
                        let angle = slice.midAngle
                        let labelPoint = CGPoint(
                            x: center.x + cos(angle.radians) * radius * 0.70,
                            y: center.y + sin(angle.radians) * radius * 0.70
                        )
                        
                        Text("\(slice.percentString)")
                            .font(.caption2)
                            .foregroundColor(.white)
                            .bold()
                            .position(labelPoint)
                            .opacity(animateChart ? 1 : 0)
                            .animation(.easeOut.delay(0.2), value: animateChart)
                    }
                }
            }
            .onAppear {
                animateChart = true
            }
        }
    }
    
    // MARK: Slice Calculator
    private func computeSlices(center: CGPoint, radius: CGFloat) -> [Slice] {
        var slices: [Slice] = []
        var startAngle = Angle(degrees: -90)
        
        for item in data {
            let percent = total == 0 ? 0 : item.value / total
            let endAngle = startAngle + Angle(degrees: percent * 360)
            
            slices.append(
                Slice(id: item.id,
                      value: item.value,
                      percent: percent,
                      startAngle: startAngle,
                      endAngle: endAngle)
            )
            
            startAngle = endAngle
        }
        return slices
    }
}

// MARK: Slice Model
struct Slice: Identifiable {
    let id: UUID
    let value: Double
    let percent: Double
    let startAngle: Angle
    let endAngle: Angle
    
    var midAngle: Angle {
        Angle(degrees: (startAngle.degrees + endAngle.degrees) / 2)
    }
    
    var percentString: String {
        String(format: "%.0f%%", percent * 100)
    }
}

// MARK: Slice Shape
struct PieSliceShape: Shape {
    let startAngle: Angle
    let endAngle: Angle
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        
        path.move(to: center)
        
        path.addArc(center: center,
                    radius: radius,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false)
        
        return path
    }
}
