import Foundation

struct MatchingService {
    static func match(currentUser: AppUser, candidates: [AppUser]) -> [MatchedUser] {
        candidates
            .filter { $0.id != currentUser.id }
            .map { candidate in
                let (score, breakdown) = computeScore(from: currentUser, to: candidate)
                return MatchedUser(id: candidate.id, user: candidate, score: score, scoreBreakdown: breakdown)
            }
            .sorted { $0.score > $1.score }
    }

    private static func computeScore(from user: AppUser, to candidate: AppUser) -> (Int, [String: Int]) {
        var total = 0
        var breakdown: [String: Int] = [:]

        // Budget similarity (max 40 pts)
        let budgetDiff = abs(user.budget - candidate.budget)
        let budgetScore: Int
        if budgetDiff < 100 { budgetScore = 40 }
        else if budgetDiff < 200 { budgetScore = 30 }
        else if budgetDiff < 400 { budgetScore = 15 }
        else { budgetScore = 0 }
        breakdown["Budget"] = budgetScore
        total += budgetScore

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
}
