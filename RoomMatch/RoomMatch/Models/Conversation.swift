import Foundation

struct Conversation: Identifiable, Codable, Hashable {
    var id: String
    var participantIds: [String]
    var participantNames: [String: String]
    var participantProfileImages: [String: String] // userId -> imageUrl
    var lastMessage: String
    var lastMessageTimestamp: Date
    var unreadCounts: [String: Int] // Map of userId to count
    
    // UI Helpers
    func otherUserId(currentId: String) -> String {
        participantIds.first(where: { $0 != currentId }) ?? ""
    }
    
    func otherUserName(currentId: String) -> String {
        let otherId = otherUserId(currentId: currentId)
        return participantNames[otherId] ?? "Unknown"
    }
    
    func otherUserImageUrl(currentId: String) -> String? {
        let otherId = otherUserId(currentId: currentId)
        return participantProfileImages[otherId]
    }
    
    func unreadCount(for userId: String) -> Int {
        unreadCounts[userId] ?? 0
    }
    
    var dictionary: [String: Any] {
        return [
            "id": id,
            "participantIds": participantIds,
            "participantNames": participantNames,
            "participantProfileImages": participantProfileImages,
            "lastMessage": lastMessage,
            "lastMessageTimestamp": lastMessageTimestamp.timeIntervalSince1970,
            "unreadCounts": unreadCounts
        ]
    }
    
    static func from(_ dict: [String: Any]) -> Conversation? {
        guard
            let id = dict["id"] as? String,
            let participantIds = dict["participantIds"] as? [String],
            let participantNames = dict["participantNames"] as? [String: String],
            let lastMessage = dict["lastMessage"] as? String,
            let ts = dict["lastMessageTimestamp"] as? Double
        else { return nil }
        
        // Robust decoding of unread counts
        var decipheredCounts: [String: Int] = [:]
        if let rawCounts = dict["unreadCounts"] as? [String: Any] {
            for (uid, count) in rawCounts {
                if let intCount = count as? Int {
                    decipheredCounts[uid] = intCount
                } else if let nsNumber = count as? NSNumber {
                    decipheredCounts[uid] = nsNumber.intValue
                }
            }
        }
        
        return Conversation(
            id: id,
            participantIds: participantIds,
            participantNames: participantNames,
            participantProfileImages: dict["participantProfileImages"] as? [String: String] ?? [:],
            lastMessage: lastMessage,
            lastMessageTimestamp: Date(timeIntervalSince1970: ts),
            unreadCounts: decipheredCounts
        )
    }
}
