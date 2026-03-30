import SwiftUI

struct SplashView: View {
    @State private var opacity = 0.0
    @State private var scale = 0.8

    var body: some View {
        ZStack {
            Color("AccentColor")
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "house.and.flag.fill")
                    .font(.system(size: 72))
                    .foregroundColor(.white)
                    .scaleEffect(scale)
                    .opacity(opacity)

                Text("RoomMatch")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .opacity(opacity)

                Text("Find your perfect roommate")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
                    .opacity(opacity)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                opacity = 1.0
                scale = 1.0
            }
        }
    }
}
