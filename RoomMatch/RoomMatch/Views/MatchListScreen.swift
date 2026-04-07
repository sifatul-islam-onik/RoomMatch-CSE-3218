import SwiftUI

struct MatchListScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = MatchViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView("Finding matches...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.matches.isEmpty {
                    ContentUnavailableView(
                        "No Matches Yet",
                        systemImage: "heart.slash",
                        description: Text("Complete your profile to find compatible roommates.")
                    )
                } else {
                    List(viewModel.matches) { match in
                        NavigationLink(destination: ChatScreen(
                            otherUser: match.user,
                            otherUserId: match.user.id,
                            otherUserName: match.user.name
                        )) {
                            MatchRowView(match: match)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Roommate Matches")
            .task {
                if let user = authViewModel.currentUser {
                    await viewModel.loadMatches(for: user)
                }
            }
            .refreshable {
                if let user = authViewModel.currentUser {
                    await viewModel.loadMatches(for: user)
                }
            }
        }
    }
}

struct MatchRowView: View {
    let match: MatchedUser

    var scoreColor: Color {
        if match.score >= 70 { return .green }
        if match.score >= 40 { return .orange }
        return .red
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 50, height: 50)
                Text(match.user.name.prefix(1).uppercased())
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(match.user.name)
                    .font(.headline)
                HStack(spacing: 8) {
                    Label(match.user.sleepSchedule.rawValue, systemImage: "moon.zzz.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Label("$\(Int(match.user.budget))/mo", systemImage: "dollarsign")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .stroke(scoreColor.opacity(0.3), lineWidth: 4)
                        .frame(width: 48, height: 48)
                    Circle()
                        .trim(from: 0, to: CGFloat(match.score) / 100)
                        .stroke(scoreColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 48, height: 48)
                        .rotationEffect(.degrees(-90))
                    Text("\(match.score)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(scoreColor)
                }
                Text("match")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}
