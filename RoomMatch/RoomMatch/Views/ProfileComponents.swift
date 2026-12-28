import SwiftUI

// MARK: - Header

struct ProfileHeaderView: View {
    let user: AppUser

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                if let profileUrl = user.profileImageUrl, let url = URL(string: profileUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable()
                             .scaledToFill()
                    } placeholder: {
                        ProgressView()
                    }
                    .frame(width: 90, height: 90)
                    .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Color.indigo)
                        .frame(width: 90, height: 90)
                    Text(user.name.prefix(1).uppercased())
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .shadow(color: .indigo.opacity(0.4), radius: 10, y: 4)

            Text(user.name)
                .font(.title2.bold())

            Text("\(user.age) • \(user.gender)")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if !user.bio.isEmpty {
                Text(user.bio)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .padding(.top, 20)
    }
}

// MARK: - Info Section

struct ProfileInfoSection: View {
    let user: AppUser

    var body: some View {
        VStack(spacing: 12) {
            ProfileInfoCard(title: "Lifestyle") {
                InfoRow(icon: "moon.zzz.fill", label: "Sleep", value: user.sleepSchedule.rawValue, color: .indigo)
                InfoRow(icon: "sparkles", label: "Cleanliness", value: user.cleanliness.rawValue, color: .blue)
                InfoRow(icon: "flame.fill", label: "Smoking", value: user.smoking ? "Yes" : "No", color: user.smoking ? .orange : .green)
                InfoRow(icon: "pawprint.fill", label: "Pets", value: user.pets ? "Yes" : "No", color: user.pets ? .brown : .green)
            }

            ProfileInfoCard(title: "Budget") {
                InfoRow(icon: "banknote.fill", label: "Monthly budget", value: user.budgetText, color: .green)
            }
        }
        .padding(.horizontal, 20)
    }
}

struct ProfileInfoCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.caption.bold())
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content
            }
            .background(Color(.systemBackground))
            .cornerRadius(14)
            .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
        }
    }
}

struct InfoRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 28)
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.bold())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        Divider().padding(.leading, 52)
    }
}
// MARK: - Room Card

struct UserRoomCard: View {
    let room: Room

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(room.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(room.type.map { "\($0.rawValue) · Monthly Rent" } ?? "Monthly Rent")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                }
                Spacer()
                
                Text("৳\(Int(room.price))")
                    .font(.title3.bold())
                    .foregroundColor(.indigo)
            }

            if !room.description.isEmpty {
                Text(room.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 3)
    }
}
