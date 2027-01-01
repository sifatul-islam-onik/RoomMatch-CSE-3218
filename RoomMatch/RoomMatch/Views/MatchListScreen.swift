import SwiftUI

struct MatchListScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = MatchViewModel()
    @ObservedObject var blockStore = BlockStore.shared
    
    // Navigation state
    @State private var selectedUserForProfile: AppUser?
    @State private var selectedUserForChat: AppUser?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // ── Search Banner ──────────────────────────────────────────
                if LocationManager.shared.searchCenter != nil {
                    HStack {
                        Image(systemName: "mappin.and.ellipse")
                        Text("Searching near pinned location")
                            .font(.subheadline.bold())
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.indigo.opacity(0.1))
                    .foregroundColor(.indigo)
                    .transition(.move(edge: .top))
                }

                Group {
                    if viewModel.isLoading {
                        ProgressView("Finding matches...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if LocationManager.shared.searchCenter == nil {
                        ContentUnavailableView(
                            "Tap the Map to Match",
                            systemImage: "map.fill",
                            description: Text("Place a pin on the Explore page to find roommates within a 5 km radius of that location. Your pin also lets people nearby match with you.")
                        )
                    } else if viewModel.matches.isEmpty {
                        ContentUnavailableView(
                            "No Users Nearby",
                            systemImage: "location.slash",
                            description: Text("We couldn't find any compatible roommates within 5 km of your pinned location.")
                        )
                    } else {
                        List(viewModel.matches) { match in
                            MatchRowView(
                                match: match,
                                onProfileTap: { selectedUserForProfile = match.user },
                                onChatTap: { selectedUserForChat = match.user }
                            )
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("Roommate Matches")
            .navigationDestination(item: $selectedUserForProfile) { user in
                UserProfileView(user: user)
            }
            .navigationDestination(item: $selectedUserForChat) { user in
                ChatScreen(
                    otherUser: user,
                    otherUserId: user.id,
                    otherUserName: user.name
                )
            }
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
            .onChange(of: blockStore.ids) {
                Task {
                    if let user = authViewModel.currentUser {
                        await viewModel.loadMatches(for: user)
                    }
                }
            }
            .onChange(of: LocationManager.shared.searchCenter) { _ in
                // Automatically refresh matches when the custom pin moves
                Task {
                    if let user = authViewModel.currentUser {
                        await viewModel.loadMatches(for: user)
                    }
                }
            }
        }
    }
}

struct MatchRowView: View {
    let match: MatchedUser
    let onProfileTap: () -> Void
    let onChatTap: () -> Void

    var scoreColor: Color {
        if match.score >= 80 { return .green }
        if match.score >= 50 { return .orange }
        return .red
    }

    var body: some View {
        Button(action: onProfileTap) {
            HStack(spacing: 16) {
                // Avatar
                ZStack {
                    if let profileUrl = match.user.profileImageUrl, let url = URL(string: profileUrl) {
                        AsyncImage(url: url) { image in
                            image.resizable()
                                 .scaledToFill()
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(width: 54, height: 54)
                        .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(Color.indigo)
                            .frame(width: 54, height: 54)
                        
                        Text(match.user.name.prefix(1).uppercased())
                            .font(.title3.bold())
                            .foregroundColor(.white)
                    }
                }
                .shadow(color: .indigo.opacity(0.2), radius: 4, y: 2)

                // Info Section
                VStack(alignment: .leading, spacing: 6) {
                    Text(match.user.name)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(match.scoreBreakdown.map { "\($0.label) \($0.points)/\($0.maxPoints)" }.joined(separator: " · "))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                // Actions & Score
                HStack(spacing: 14) {
                    // Match Score Ring
                    ZStack {
                        Circle()
                            .stroke(Color(.systemGray5), lineWidth: 3)
                            .frame(width: 44, height: 44)
                        Circle()
                            .trim(from: 0, to: CGFloat(match.score) / 100)
                            .stroke(
                                scoreColor,
                                style: StrokeStyle(lineWidth: 3, lineCap: .round)
                            )
                            .frame(width: 44, height: 44)
                            .rotationEffect(.degrees(-90))
                        
                        VStack(spacing: -2) {
                            Text("\(match.score)%")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(scoreColor)
                            Text("match")
                                .font(.system(size: 7, weight: .medium))
                                .foregroundColor(.secondary)
                                .textCase(.uppercase)
                        }
                    }

                    // Chat Button
                    Button(action: onChatTap) {
                        Image(systemName: "message.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(
                                Circle()
                                    .fill(Color.indigo)
                                    .shadow(color: .indigo.opacity(0.3), radius: 4, y: 2)
                            )
                    }
                    .accessibilityLabel("Message \(match.user.name)")
                    .buttonStyle(.plain) // Important to keep it separate from the row button
                    .simultaneousGesture(TapGesture().onEnded { onChatTap() }) // Ensure tap registers
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
            )
        }
        .buttonStyle(.plain)
    }
}
