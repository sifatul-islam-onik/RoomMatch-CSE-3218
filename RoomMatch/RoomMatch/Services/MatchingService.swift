import Foundation
import CoreLocation

struct MatchingService {
    static func match(currentUser: AppUser, candidates: [AppUser], allRooms: [Room] = [], matchingCenter: CLLocationCoordinate2D? = nil) -> [MatchedUser] {
        // Return empty if no custom pin is placed (as per user requested fallback)
        guard let centerCBox = matchingCenter else { return [] }
        let center = centerCBox
        // A taken or expired room says nothing about where someone is looking now
        let allRooms = allRooms.filter { $0.isListed() }
        
        return candidates
            .filter { candidate in
                // 1. Basic filters (not self and same gender)
                guard candidate.id != currentUser.id && candidate.gender == currentUser.gender else { return false }
                
                // 2. Proximity filter (relative to the pinned center)
                let candidateRooms = allRooms.filter { $0.ownerId == candidate.id }
                let dist = calculateDistance(center: center, to: candidate, candidateRooms: candidateRooms)
                return dist <= 5000 
            }
            .map { candidate in
                let candidateRooms = allRooms.filter { $0.ownerId == candidate.id }
                let (score, breakdown) = computeScore(center: center, from: currentUser, to: candidate, candidateRooms: candidateRooms)
                return MatchedUser(id: candidate.id, user: candidate, score: score, scoreBreakdown: breakdown)
            }
            .sorted { $0.score > $1.score }
    }

    private static func computeScore(center: CLLocationCoordinate2D, from user: AppUser, to candidate: AppUser, candidateRooms: [Room]) -> (Int, [ScoreComponent]) {
        // Proximity scoring (max 30 pts) relative to center
        let distance = calculateDistance(center: center, to: candidate, candidateRooms: candidateRooms)
        let proximityScore: Int
        if distance < 1000 { proximityScore = 30 }
        else if distance < 2000 { proximityScore = 22 }
        else if distance < 3500 { proximityScore = 15 }
        else if distance <= 5000 { proximityScore = 7 }
        else { proximityScore = 0 }

        // The maximums add up to 100
        var breakdown = [
            ScoreComponent(label: "Proximity", points: proximityScore, maxPoints: 30),
            ScoreComponent(label: "Sleep", points: user.sleepSchedule == candidate.sleepSchedule ? 20 : 0, maxPoints: 20),
            ScoreComponent(label: "Smoking", points: user.smoking == candidate.smoking ? 15 : 0, maxPoints: 15),
            ScoreComponent(label: "Cleanliness", points: cleanlinessScore(user.cleanliness, candidate.cleanliness), maxPoints: 10),
            ScoreComponent(label: "Pets", points: user.pets == candidate.pets ? 10 : 0, maxPoints: 10)
        ]
        // Left out when either budget is unknown, so nobody is marked down for it
        if let budgetPoints = budgetScore(user.budget, candidate.budget) {
            breakdown.append(ScoreComponent(label: "Budget", points: budgetPoints, maxPoints: 15))
        }

        let points = breakdown.reduce(0) { $0 + $1.points }
        let maxPoints = breakdown.reduce(0) { $0 + $1.maxPoints }
        let score = Int((Double(points) / Double(maxPoints) * 100).rounded())
        return (score, breakdown)
    }

    /// Compares the smaller budget to the larger one. Returns nil if either is not set.
    private static func budgetScore(_ a: Double, _ b: Double) -> Int? {
        guard a > 0, b > 0 else { return nil }
        let ratio = min(a, b) / max(a, b)
        if ratio >= 0.8 { return 15 }
        if ratio >= 0.6 { return 8 }
        return 0
    }

    /// Full points for the same level, half for one level apart, none for low vs high.
    private static func cleanlinessScore(_ a: CleanlinessLevel, _ b: CleanlinessLevel) -> Int {
        if a == b { return 10 }
        return a == .medium || b == .medium ? 5 : 0
    }
    
    private static func calculateDistance(center: CLLocationCoordinate2D, to candidate: AppUser, candidateRooms: [Room]) -> Double {
        let locA = CLLocation(latitude: center.latitude, longitude: center.longitude)
        
        var minDistance: Double = .infinity
        
        // Check profile location if it exists
        if candidate.latitude != 0 || candidate.longitude != 0 {
            let locB = CLLocation(latitude: candidate.latitude, longitude: candidate.longitude)
            minDistance = locA.distance(from: locB)
        }
        
        // Also check any rooms they have posted
        for room in candidateRooms {
            let roomLoc = CLLocation(latitude: room.latitude, longitude: room.longitude)
            let dist = locA.distance(from: roomLoc)
            if dist < minDistance {
                minDistance = dist
            }
        }
        
        return minDistance
    }
}
