import Foundation
import CoreLocation

struct MatchingService {
    static func match(currentUser: AppUser, candidates: [AppUser], matchingCenter: CLLocationCoordinate2D? = nil) -> [MatchedUser] {
        // Return empty if no custom pin is placed (as per user requested fallback)
        guard let centerCBox = matchingCenter else { return [] }
        let center = centerCBox
        
        return candidates
            .filter { candidate in
                // 1. Basic filters (not self and same gender)
                guard candidate.id != currentUser.id && candidate.gender == currentUser.gender else { return false }
                
                // 2. Proximity filter (relative to the pinned center)
                let dist = calculateDistance(center: center, to: candidate)
                return dist <= 5000 
            }
            .map { candidate in
                let (score, breakdown) = computeScore(center: center, from: currentUser, to: candidate)
                return MatchedUser(id: candidate.id, user: candidate, score: score, scoreBreakdown: breakdown)
            }
            .sorted { $0.score > $1.score }
    }

    private static func computeScore(center: CLLocationCoordinate2D, from user: AppUser, to candidate: AppUser) -> (Int, [String: Int]) {
        var total = 0
        var breakdown: [String: Int] = [:]

        // Proximity scoring (max 40 pts) relative to center
        let distance = calculateDistance(center: center, to: candidate)
        let proximScore: Int
        if distance < 1000 { proximScore = 40 }
        else if distance < 2000 { proximScore = 30 }
        else if distance < 3500 { proximScore = 20 }
        else if distance <= 5000 { proximScore = 10 }
        else { proximScore = 0 }
        
        breakdown["Proximity"] = proximScore
        total += proximScore

        // Sleep schedule (max 25 pts)
        let sleepScore = user.sleepSchedule == candidate.sleepSchedule ? 25 : 0
        breakdown["Sleep Schedule"] = sleepScore
        total += sleepScore

        // Smoking (max 20 pts)
        let smokingScore = user.smoking == candidate.smoking ? 20 : 0
        breakdown["Smoking"] = smokingScore
        total += smokingScore

        // Pets (max 15 pts)
        let petsScore = user.pets == candidate.pets ? 15 : 0
        breakdown["Pets"] = petsScore
        total += petsScore

        return (total, breakdown)
    }
    
    private static func calculateDistance(center: CLLocationCoordinate2D, to candidate: AppUser) -> Double {
        let locA = CLLocation(latitude: center.latitude, longitude: center.longitude)
        let locB = CLLocation(latitude: candidate.latitude, longitude: candidate.longitude)
        return locA.distance(from: locB)
    }
}
