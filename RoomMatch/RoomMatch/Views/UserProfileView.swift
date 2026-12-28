import SwiftUI

struct UserProfileView: View {
    let userId: String?
    @ObservedObject var blockStore = BlockStore.shared
    @State private var user: AppUser?
    @State private var userRooms: [Room] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    init(userId: String) {
        self.userId = userId
        self._user = State(initialValue: nil)
    }
    
    init(user: AppUser) {
        self.userId = user.id
        self._user = State(initialValue: user)
    }
    
    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading Profile...")
            } else if let user = user {
                ScrollView {
                    VStack(spacing: 24) {
                        ProfileHeaderView(user: user)
                        
                        ProfileInfoSection(user: user)
                        
                        // Posted Rooms Section
                        if !userRooms.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Posted Rooms")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)
                                    .textCase(.uppercase)
                                    .padding(.horizontal, 24)
                                
                                ForEach(userRooms) { room in
                                    UserRoomCard(room: room)
                                        .padding(.horizontal, 20)
                                }
                            }
                        }
                        
                        // Message button
                        if blockStore.isBlocked(user.id) {
                            Text("You blocked \(user.name). Unblock them from the menu above to send a message.")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        } else {
                            NavigationLink(destination: ChatScreen(
                                otherUser: user,
                                otherUserId: user.id,
                                otherUserName: user.name
                            )) {
                                Label("Message \(user.name)", systemImage: "message.fill")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.indigo)
                                    .cornerRadius(14)
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                    .padding(.bottom, 32)
                }
            } else if let error = errorMessage {
                ContentUnavailableView(
                    "Error",
                    systemImage: "exclamationmark.triangle",
                    description: Text(error)
                )
            } else {
                Text("User not found")
            }
        }
        .navigationTitle(user?.name ?? "Profile")
        .navigationBarTitleDisplayMode(.inline)
        .safetyActions(userId: user?.id ?? "", userName: user?.name ?? "")
        .task {
            if let uid = userId {
                if user == nil {
                    await fetchUser(uid: uid)
                }
                await fetchRooms(uid: uid)
            }
        }
    }
    
    private func fetchUser(uid: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            if let fetched = try await FirebaseService.shared.fetchUser(uid: uid) {
                self.user = fetched
            } else {
                self.errorMessage = "Could not find user details."
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    private func fetchRooms(uid: String) async {
        do {
            self.userRooms = try await FirebaseService.shared.fetchRooms(by: uid).filter { $0.isListed() }
        } catch {
            print("Error fetching user rooms: \(error.localizedDescription)")
        }
    }
}
