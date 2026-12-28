import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            MapScreen()
                .tabItem {
                    Label("Explore", systemImage: "map.fill")
                }
                .tag(0)

            ChatListScreen()
                .tabItem {
                    Label("Messages", systemImage: "message.fill")
                }
                .tag(1)

            MatchListScreen()
                .tabItem {
                    Label("Matches", systemImage: "person.2.fill")
                }
                .tag(2)

            AddRoomScreen(selectedTab: $selectedTab)
                .tabItem {
                    Label("Add Room", systemImage: "plus.circle.fill")
                }
                .tag(3)

            ProfileScreen()
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle.fill")
                }
                .tag(4)
        }
        .accentColor(.indigo)
        .onAppear {
            if let userId = authViewModel.currentUser?.id {
                BlockStore.shared.start(userId: userId)
            }
        }
        .onDisappear {
            BlockStore.shared.stop()
        }
    }
}
