import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirebaseService {
    static let shared = FirebaseService()
    private let db = Firestore.firestore()
    private init() {}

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

    func sendMessage(_ message: Message, chatId: String) async throws {
        try await db
            .collection("chats")
            .document(chatId)
            .collection("messages")
            .document(message.id)
            .setData(message.dictionary)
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
}
