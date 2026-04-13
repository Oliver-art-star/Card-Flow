// Achievements.swift
// Achievement definitions and unlock criteria

import Foundation

struct Achievement: Identifiable {
    let id: String
    let name: String
    let desc: String
    let icon: String
}

enum AchievementService {
    static let all: [Achievement] = [
        .init(id: "first_review",  name: "First Steps",    desc: "Complete your first review",    icon: "\u{1F3AF}"),
        .init(id: "reviews_100",   name: "Century",         desc: "Complete 100 reviews",           icon: "\u{1F4AF}"),
        .init(id: "reviews_500",   name: "Scholar",         desc: "Complete 500 reviews",           icon: "\u{1F4D6}"),
        .init(id: "reviews_1000",  name: "Master",          desc: "Complete 1000 reviews",          icon: "\u{1F393}"),
        .init(id: "streak_3",      name: "On a Roll",       desc: "3-day streak",                   icon: "\u{1F525}"),
        .init(id: "streak_7",      name: "Weekly Warrior",  desc: "7-day streak",                   icon: "\u{26A1}"),
        .init(id: "streak_30",     name: "Monthly Master",  desc: "30-day streak",                  icon: "\u{1F3C6}"),
        .init(id: "level_5",       name: "Rising Star",     desc: "Reach level 5",                  icon: "\u{2B50}"),
        .init(id: "level_10",      name: "Expert",          desc: "Reach level 10",                 icon: "\u{1F31F}"),
        .init(id: "cards_50",      name: "Collector",       desc: "Have 50+ cards",                 icon: "\u{1F0CF}"),
        .init(id: "perfect_test",  name: "Perfectionist",   desc: "100% on a 10+ card test",        icon: "\u{1F48E}"),
    ]

    static func checkNewAchievements(
        earned: Set<String>,
        totalReviews: Int,
        streak: Int,
        level: Int,
        totalCards: Int
    ) -> [Achievement] {
        var newlyEarned: [Achievement] = []
        for ach in all where !earned.contains(ach.id) {
            var qualifies = false
            switch ach.id {
            case "first_review":  qualifies = totalReviews >= 1
            case "reviews_100":   qualifies = totalReviews >= 100
            case "reviews_500":   qualifies = totalReviews >= 500
            case "reviews_1000":  qualifies = totalReviews >= 1000
            case "streak_3":      qualifies = streak >= 3
            case "streak_7":      qualifies = streak >= 7
            case "streak_30":     qualifies = streak >= 30
            case "level_5":       qualifies = level >= 5
            case "level_10":      qualifies = level >= 10
            case "cards_50":      qualifies = totalCards >= 50
            default: break
            }
            if qualifies { newlyEarned.append(ach) }
        }
        return newlyEarned
    }
}
