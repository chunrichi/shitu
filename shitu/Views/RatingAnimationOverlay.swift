import SwiftUI

struct RatingAnimationOverlay: View {
    let rating: Int
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // 背景遮罩
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            // 评分动画
            VStack(spacing: 16) {
                Text("评分: \(rating)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.system(size: 32))
                            .foregroundColor(star <= rating ? .yellow : .white.opacity(0.5))
                            .scaleEffect(star <= rating && isAnimating ? 1.5 : 1.0)
                            .animation(
                                .spring(response: 0.6, dampingFraction: 0.6)
                                    .delay(Double(star - 1) * 0.1),
                                value: isAnimating
                            )
                    }
                }
            }
            .padding(32)
            .background(Color.black.opacity(0.8))
            .cornerRadius(16)
            .scaleEffect(isAnimating ? 1.0 : 0.8)
            .opacity(isAnimating ? 1.0 : 0.0)
            .animation(.spring(response: 0.6, dampingFraction: 0.7), value: isAnimating)
        }
        .onAppear {
            withAnimation {
                isAnimating = true
            }
            
            // 2秒后自动消失
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation {
                    isAnimating = false
                }
            }
        }
    }
}

#Preview {
    RatingAnimationOverlay(rating: 3)
        .frame(width: 400, height: 300)
}
