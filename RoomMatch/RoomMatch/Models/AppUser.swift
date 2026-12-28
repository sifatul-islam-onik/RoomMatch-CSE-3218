import Foundation
import FirebaseFirestore

enum SleepSchedule: String, Codable, CaseIterable {
    case early = "Early Bird"
    case night = "Night Owl"
}

enum CleanlinessLevel: String, Codable, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
}

struct AppUser: Identifiable, Codable, Equatable, Hashable {
    /// Top of the budget slider, meaning "this much or more".
    static let budgetLimit: Double = 20000
    /// Accounts created before budgets were editable were all saved with this value.
    private static let legacyDefaultBudget: Double = 500

    var id: String
    var name: String
    var age: Int
    var gender: String
    /// Monthly rent budget in BDT. 0 means the user has not set one.
    var budget: Double
    var latitude: Double
    var longitude: Double
    var sleepSchedule: SleepSchedule
    var cleanliness: CleanlinessLevel
    var smoking: Bool
    var pets: Bool
    var bio: String
    var profileImageUrl: String?
    var profileImageFileId: String?

    init(
        id: String = UUID().uuidString,
        name: String = "",
        age: Int = 18,
        gender: String = "Male",
        budget: Double = 0,
        latitude: Double = 0,
        longitude: Double = 0,
        sleepSchedule: SleepSchedule = .early,
        cleanliness: CleanlinessLevel = .medium,
        smoking: Bool = false,
        pets: Bool = false,
        bio: String = "",
        profileImageUrl: String? = nil,
        profileImageFileId: String? = nil
    ) {
        self.id = id
        self.name = name
        self.age = age
        self.gender = gender
        self.budget = budget
        self.latitude = latitude
        self.longitude = longitude
        self.sleepSchedule = sleepSchedule
        self.cleanliness = cleanliness
        self.smoking = smoking
        self.pets = pets
        self.bio = bio
        self.profileImageUrl = profileImageUrl
        self.profileImageFileId = profileImageFileId
    }

    var budgetText: String {
        guard budget > 0 else { return "Not set" }
        let amount = budget.formatted(.number.precision(.fractionLength(0)))
        return "৳\(amount)\(budget >= Self.budgetLimit ? "+" : "")/mo"
    }

    var dictionary: [String: Any] {
        var dict: [String: Any] = [
            "id": id,
            "name": name,
            "age": age,
            "gender": gender,
            "budget": budget,
            "latitude": latitude,
            "longitude": longitude,
            "sleepSchedule": sleepSchedule.rawValue,
            "cleanliness": cleanliness.rawValue,
            "smoking": smoking,
            "pets": pets,
            "bio": bio
        ]
        if let profileImageUrl = profileImageUrl {
            dict["profileImageUrl"] = profileImageUrl
        }
        if let profileImageFileId = profileImageFileId {
            dict["profileImageFileId"] = profileImageFileId
        }
        return dict
    }

    static func from(_ dict: [String: Any]) -> AppUser? {
        guard
            let id = dict["id"] as? String,
            let name = dict["name"] as? String,
            let age = dict["age"] as? Int,
            let gender = dict["gender"] as? String,
            let budget = dict["budget"] as? Double,
            let latitude = dict["latitude"] as? Double,
            let longitude = dict["longitude"] as? Double,
            let sleepRaw = dict["sleepSchedule"] as? String,
            let sleep = SleepSchedule(rawValue: sleepRaw),
            let cleanRaw = dict["cleanliness"] as? String,
            let clean = CleanlinessLevel(rawValue: cleanRaw),
            let smoking = dict["smoking"] as? Bool,
            let pets = dict["pets"] as? Bool
        else { return nil }

        return AppUser(
            id: id,
            name: name,
            age: age,
            gender: gender,
            budget: budget == legacyDefaultBudget ? 0 : budget,
            latitude: latitude,
            longitude: longitude,
            sleepSchedule: sleep,
            cleanliness: clean,
            smoking: smoking,
            pets: pets,
            bio: dict["bio"] as? String ?? "",
            profileImageUrl: dict["profileImageUrl"] as? String,
            profileImageFileId: dict["profileImageFileId"] as? String
        )
    }

}
