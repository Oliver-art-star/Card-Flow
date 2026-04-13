// SM2Engine.swift
// Standalone SM-2 spaced repetition algorithm implementation

import Foundation

enum SM2Engine {
    struct Result {
        let easiness: Double
        let interval: Int
        let repetitions: Int
        let nextReview: Date
    }

    /// Calculates the next review schedule based on a quality rating (0-5)
    static func review(
        quality: Int,
        easiness: Double,
        interval: Int,
        repetitions: Int
    ) -> Result {
        let q = Double(quality)

        let newEasiness = max(1.3, easiness + 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))

        let newInterval: Int
        let newReps: Int

        if quality < 3 {
            newReps = 0
            newInterval = 1
        } else {
            newReps = repetitions + 1
            if repetitions == 0 {
                newInterval = 1
            } else if repetitions == 1 {
                newInterval = 6
            } else {
                newInterval = Int(round(Double(interval) * newEasiness))
            }
        }

        let nextDate = Calendar.current.date(byAdding: .day, value: newInterval, to: Date()) ?? Date()

        return Result(
            easiness: newEasiness,
            interval: newInterval,
            repetitions: newReps,
            nextReview: nextDate
        )
    }
}
