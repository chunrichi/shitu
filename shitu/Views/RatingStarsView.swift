import SwiftUI

struct RatingStarsView: View {
    let rating: Int?
    let onRatingTap: (Int) -> Void
    let size: CGFloat
    
    init(rating: Int?, onRatingTap: @escaping (Int) -> Void, size: CGFloat = 24) {
        self.rating = rating
        self.onRatingTap = onRatingTap
        self.size = size
    }
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { star in
                Button(action: {
                    onRatingTap(star)
                }) {
                    Image(systemName: star <= (rating ?? 0) ? "star.fill" : "star")
                        .font(.system(size: size))
                        .foregroundColor(star <= (rating ?? 0) ? .yellow : .white.opacity(0.7))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        RatingStarsView(rating: nil, onRatingTap: { _ in })
            .padding()
            .background(Color.black)
        
        RatingStarsView(rating: 3, onRatingTap: { _ in })
            .padding()
            .background(Color.black)
        
        RatingStarsView(rating: 5, onRatingTap: { _ in })
            .padding()
            .background(Color.black)
    }
}
