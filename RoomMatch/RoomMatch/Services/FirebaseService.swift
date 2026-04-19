import Foundation
import Network
import FirebaseAuth
import FirebaseFirestore

final class FirebaseService {
    static let shared = FirebaseService()
    private let db = Firestore.firestore()

    private let networkMonitor = NWPathMonitor()
    private let networkMonitorQueue = DispatchQueue(label: "com.roommatch.firebase.network-monitor")
    private let stateQueue = DispatchQueue(label: "com.roommatch.firebase.state")
    private let backendProbeURL = URL(string: "https://firestore.googleapis.com/")!
    private var hasStartedNetworkMonitoring = false
    private var isFirestoreNetworkDisabled = false
    private var isBackendReachable = false
    private var reachabilityProbeTask: Task<Void, Never>?

    private init() {}

    // MARK: - Network Awareness

    func configureNetworkAwareness() {
        let shouldStart: Bool = stateQueue.sync {
            if hasStartedNetworkMonitoring {
                return false
            }
            hasStartedNetworkMonitoring = true
            isFirestoreNetworkDisabled = true
            isBackendReachable = false
            return true
        }

        guard shouldStart else { return }

        // Start in offline mode first; we'll enable only after an explicit backend probe.
        Task {
            try? await db.disableNetwork()
        }

        networkMonitor.pathUpdateHandler = { [weak self] path in
            self?.handleNetworkPathUpdate(path.status)
        }
        networkMonitor.start(queue: networkMonitorQueue)

        // Apply current status immediately to avoid startup connection spam when offline.
        handleNetworkPathUpdate(networkMonitor.currentPath.status)
    }

    private func handleNetworkPathUpdate(_ status: NWPath.Status) {
        switch status {
        case .satisfied:
            scheduleBackendProbe()
        case .requiresConnection, .unsatisfied:
            cancelBackendProbe()
            setBackendReachable(false)
            setFirestoreNetworkEnabled(false)
        @unknown default:
            cancelBackendProbe()
            setBackendReachable(false)
            setFirestoreNetworkEnabled(false)
        }
    }

    private func scheduleBackendProbe() {
        let task = Task { [weak self] in
            guard let self else { return }

            let reachable = await self.probeFirestoreBackend()
            guard !Task.isCancelled else { return }

            self.setBackendReachable(reachable)
            self.setFirestoreNetworkEnabled(reachable)
        }

        stateQueue.sync {
            reachabilityProbeTask?.cancel()
            reachabilityProbeTask = task
        }
    }

    private func cancelBackendProbe() {
        let task: Task<Void, Never>? = stateQueue.sync {
            let activeTask = reachabilityProbeTask
            reachabilityProbeTask = nil
            return activeTask
        }
        task?.cancel()
    }

    private func setBackendReachable(_ reachable: Bool) {
        stateQueue.sync {
            isBackendReachable = reachable
        }
    }

    private func probeFirestoreBackend() async -> Bool {
        var request = URLRequest(url: backendProbeURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 6
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            return (200...599).contains(http.statusCode)
        } catch {
            return false
        }
    }

    private func setFirestoreNetworkEnabled(_ enabled: Bool) {
        Task {
            let shouldApplyChange: Bool = stateQueue.sync {
                if enabled {
                    if !isFirestoreNetworkDisabled {
                        return false
                    }
                    isFirestoreNetworkDisabled = false
                    return true
                }

                if isFirestoreNetworkDisabled {
                    return false
                }
                isFirestoreNetworkDisabled = true
                return true
            }

            guard shouldApplyChange else { return }

            do {
                if enabled {
                    try await db.enableNetwork()
                } else {
                    try await db.disableNetwork()
                }
            } catch {
                // Roll back the state so next path update can retry the toggle.
                stateQueue.sync {
                    isFirestoreNetworkDisabled = !enabled
                }
                print("Firestore network toggle error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Auth

    func signIn(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        return result.user.uid
    }

    func signUp(email: String, password: String) async throws -> String {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        return result.user.uid
    }

    func signOut() throws {
        try Auth.auth().signOut()
    }

    var currentUID: String? {
        Auth.auth().currentUser?.uid
    }

    // MARK: - Users

    func saveUser(_ user: AppUser) async throws {
        try await db.collection("users").document(user.id).setData(user.dictionary)
    }

    func fetchUser(uid: String) async throws -> AppUser? {
        let doc = try await db.collection("users").document(uid).getDocument()
        guard let data = doc.data() else { return nil }
        return AppUser.from(data)
    }

    func fetchAllUsers() async throws -> [AppUser] {
        let snapshot = try await db.collection("users").getDocuments()
        return snapshot.documents.compactMap { AppUser.from($0.data()) }
    }

    // MARK: - Rooms

    func saveRoom(_ room: Room) async throws {
        try await db.collection("rooms").document(room.id).setData(room.dictionary)
    }

    func fetchRooms() async throws -> [Room] {
        let snapshot = try await db.collection("rooms").getDocuments()
        return snapshot.documents.compactMap { Room.from($0.data()) }
    }

    func fetchRooms(by ownerId: String) async throws -> [Room] {
        let snapshot = try await db.collection("rooms")
            .whereField("ownerId", isEqualTo: ownerId)
            .getDocuments()
        return snapshot.documents.compactMap { Room.from($0.data()) }
    }

    func deleteRoom(roomId: String) async throws {
        try await db.collection("rooms").document(roomId).delete()
    }

    func listenToRooms(onChange: @escaping ([Room]) -> Void) -> ListenerRegistration {
        return db.collection("rooms").addSnapshotListener { snapshot, _ in
            guard let docs = snapshot?.documents else { return }
            let rooms = docs.compactMap { Room.from($0.data()) }
            onChange(rooms)
        }
    }

    // MARK: - Chat

    func chatId(userA: String, userB: String) -> String {
        let sorted = [userA, userB].sorted()
        return "\(sorted[0])_\(sorted[1])"
    }

    func sendMessage(_ message: Message, chatId: String, recipientId: String, recipientName: String,
                      senderProfileImageUrl: String? = nil, recipientProfileImageUrl: String? = nil) async throws {
        // Save message to subcollection
        try await db
            .collection("chats")
            .document(chatId)
            .collection("messages")
            .document(message.id)
            .setData(message.dictionary)
        
        // 1. Ensure the conversation document exists with basic metadata
        var profileImages: [String: String] = [:]
        if let senderUrl = senderProfileImageUrl { profileImages[message.senderId] = senderUrl }
        if let recipientUrl = recipientProfileImageUrl { profileImages[recipientId] = recipientUrl }
        
        var conversationDict: [String: Any] = [
            "id": chatId,
            "participantIds": [message.senderId, recipientId],
            "participantNames": [
                message.senderId: message.senderName,
                recipientId: recipientName
            ],
            "lastMessage": message.text,
            "lastMessageTimestamp": message.timestamp.timeIntervalSince1970
        ]
        if !profileImages.isEmpty {
            conversationDict["participantProfileImages"] = profileImages
        }
        try await db.collection("conversations").document(chatId).setData(conversationDict, merge: true)
        
        // 2. Use updateData for the nested increment (this correctly handles the dot notation)
        try await db.collection("conversations").document(chatId).updateData([
            "unreadCounts.\(recipientId)": FieldValue.increment(Int64(1))
        ])
    }

    func markAsRead(chatId: String, userId: String) async {
        try? await db.collection("conversations").document(chatId).updateData([
            "unreadCounts.\(userId)": 0
        ])
    }

    func listenToMessages(chatId: String, onChange: @escaping ([Message]) -> Void) -> ListenerRegistration {
        return db
            .collection("chats")
            .document(chatId)
            .collection("messages")
            .order(by: "timestamp")
            .addSnapshotListener { snapshot, _ in
                guard let docs = snapshot?.documents else { return }
                let msgs = docs.compactMap { Message.from($0.data()) }
                onChange(msgs)
            }
    }
    
    func listenToConversations(userId: String, onChange: @escaping ([Conversation]) -> Void) -> ListenerRegistration {
        return db.collection("conversations")
            .whereField("participantIds", arrayContains: userId)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    print("Firestore Conversation Listener Error: \(error.localizedDescription)")
                    onChange([])
                    return
                }
                
                guard let docs = snapshot?.documents else { 
                    onChange([])
                    return 
                }
                let convos = docs.compactMap { Conversation.from($0.data()) }
                    .sorted { $0.lastMessageTimestamp > $1.lastMessageTimestamp }
                onChange(convos)
            }
    }
}
