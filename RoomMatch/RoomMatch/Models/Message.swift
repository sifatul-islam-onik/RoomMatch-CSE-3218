import Foundation

struct Message: Identifiable, Codable, Equatable {
    var id: String
    var senderId: String
    var senderName: String
    var text: String
    var timestamp: Date

    init(
        id: String = UUID().uuidString,
        senderId: String,
        senderName: String,
        text: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.senderId = senderId
        self.senderName = senderName
        self.text = text
        self.timestamp = timestamp
    }

    var dictionary: [String: Any] {
        return [
            "id": id,
            "senderId": senderId,
            "senderName": senderName,
            "text": text,
            "timestamp": timestamp.timeIntervalSince1970
        ]
    }

    static func from(_ dict: [String: Any]) -> Message? {
        guard
            let id = dict["id"] as? String,
            let senderId = dict["senderId"] as? String,
            let senderName = dict["senderName"] as? String,
            let text = dict["text"] as? String,
            let ts = dict["timestamp"] as? Double
        else { return nil }

        return Message(
            id: id,
            senderId: senderId,
            senderName: senderName,
            text: text,
            timestamp: Date(timeIntervalSince1970: ts)
        )
    }
}

struct ScoreComponent: Identifiable {
    let label: String
    let points: Int
    let maxPoints: Int

    var id: String { label }
}

struct MatchedUser: Identifiable {
    let id: String
    let user: AppUser
    let score: Int
    let scoreBreakdown: [ScoreComponent]
}
