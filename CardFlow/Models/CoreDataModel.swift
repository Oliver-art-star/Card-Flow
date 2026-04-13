// CoreDataModel.swift
// Programmatic Core Data model — no .xcdatamodeld file required

internal import CoreData
import UIKit

// MARK: - Deck Entity

@objc(CDDeck)
class CDDeck: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var name: String?
    @NSManaged var desc_: String?
    @NSManaged var color: String?
    @NSManaged var frontLang: String?
    @NSManaged var backLang: String?
    @NSManaged var createdAt: Date?
    @NSManaged var cards: NSSet?

    var cardsArray: [CDCard] {
        (cards?.allObjects as? [CDCard])?.sorted { ($0.createdAt ?? .distantPast) < ($1.createdAt ?? .distantPast) } ?? []
    }

    var totalCards: Int { cards?.count ?? 0 }

    var dueCards: Int {
        cardsArray.filter { ($0.nextReview ?? .distantFuture) <= Date() && $0.repetitions > 0 }.count
    }

    var newCards: Int {
        cardsArray.filter { $0.repetitions == 0 }.count
    }
}

// MARK: - Card Entity

@objc(CDCard)
class CDCard: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var front: String?
    @NSManaged var back: String?
    @NSManaged var hint: String?
    @NSManaged var example: String?
    @NSManaged var tags: String?
    @NSManaged var difficulty: String?
    @NSManaged var imageFrontData: Data?
    @NSManaged var imageBackData: Data?

    // SM-2 scheduling fields
    @NSManaged var easiness: Double
    @NSManaged var interval: Int32
    @NSManaged var repetitions: Int32
    @NSManaged var nextReview: Date?
    @NSManaged var totalReviews: Int32
    @NSManaged var correctCount: Int32
    @NSManaged var createdAt: Date?

    @NSManaged var deck: CDDeck?

    var accuracy: Double {
        totalReviews > 0 ? Double(correctCount) / Double(totalReviews) * 100.0 : 0
    }

    var tagsList: [String] {
        guard let tags = tags, let data = tags.data(using: .utf8),
              let arr = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return arr
    }

    /// Applies the SM-2 algorithm and updates scheduling fields
    func review(quality: Int) {
        totalReviews += 1
        if quality >= 3 { correctCount += 1 }

        let q = Double(quality)
        easiness = max(1.3, easiness + 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))

        if quality < 3 {
            repetitions = 0
            interval = 1
        } else {
            if repetitions == 0 {
                interval = 1
            } else if repetitions == 1 {
                interval = 6
            } else {
                interval = Int32(round(Double(interval) * easiness))
            }
            repetitions += 1
        }

        nextReview = Calendar.current.date(byAdding: .day, value: Int(interval), to: Date())
    }

    func resetProgress() {
        easiness = 2.5
        interval = 0
        repetitions = 0
        nextReview = Date()
        totalReviews = 0
        correctCount = 0
    }
}

// MARK: - Review Log Entity

@objc(CDReviewLog)
class CDReviewLog: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var cardId: UUID?
    @NSManaged var quality: Int32
    @NSManaged var mode: String?
    @NSManaged var inverted: Bool
    @NSManaged var reviewedAt: Date?
}

// MARK: - User Stats Entity

@objc(CDUserStats)
class CDUserStats: NSManagedObject {
    @NSManaged var totalXP: Int32
    @NSManaged var currentStreak: Int32
    @NSManaged var longestStreak: Int32
    @NSManaged var lastStudyDate: String?
    @NSManaged var achievements: String?

    var level: Int {
        var lvl = 0
        while xpForLevel(lvl + 1) <= Int(totalXP) { lvl += 1 }
        return lvl
    }

    func xpForLevel(_ l: Int) -> Int {
        Int(100.0 * pow(Double(l), 1.5))
    }

    func addXP(_ amount: Int) {
        totalXP += Int32(amount)
    }

    func updateStreak() {
        let today = Self.dateString(Date())
        let yesterday = Self.dateString(Calendar.current.date(byAdding: .day, value: -1, to: Date())!)
        guard lastStudyDate != today else { return }
        if lastStudyDate == yesterday {
            currentStreak += 1
        } else {
            currentStreak = 1
        }
        longestStreak = max(longestStreak, currentStreak)
        lastStudyDate = today
    }

    static func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

// MARK: - Identifiable Conformance

extension CDDeck: Identifiable {}
extension CDCard: Identifiable {}
extension CDReviewLog: Identifiable {}
extension CDUserStats: Identifiable {}

// MARK: - Programmatic Model Definition

enum CoreDataModelSetup {
    static func createModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let deckEntity = NSEntityDescription()
        deckEntity.name = "CDDeck"
        deckEntity.managedObjectClassName = "CDDeck"

        let cardEntity = NSEntityDescription()
        cardEntity.name = "CDCard"
        cardEntity.managedObjectClassName = "CDCard"

        let logEntity = NSEntityDescription()
        logEntity.name = "CDReviewLog"
        logEntity.managedObjectClassName = "CDReviewLog"

        let statsEntity = NSEntityDescription()
        statsEntity.name = "CDUserStats"
        statsEntity.managedObjectClassName = "CDUserStats"

        deckEntity.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("name", .stringAttributeType),
            attribute("desc_", .stringAttributeType, optional: true),
            attribute("color", .stringAttributeType, defaultValue: "#7c6cf0"),
            attribute("frontLang", .stringAttributeType, defaultValue: "en-US"),
            attribute("backLang", .stringAttributeType, defaultValue: "ru-RU"),
            attribute("createdAt", .dateAttributeType)
        ]

        cardEntity.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("front", .stringAttributeType),
            attribute("back", .stringAttributeType),
            attribute("hint", .stringAttributeType, optional: true),
            attribute("example", .stringAttributeType, optional: true),
            attribute("tags", .stringAttributeType, optional: true),
            attribute("difficulty", .stringAttributeType, optional: true),
            attribute("imageFrontData", .binaryDataAttributeType, optional: true),
            attribute("imageBackData", .binaryDataAttributeType, optional: true),
            attribute("easiness", .doubleAttributeType, defaultValue: 2.5),
            attribute("interval", .integer32AttributeType, defaultValue: 0),
            attribute("repetitions", .integer32AttributeType, defaultValue: 0),
            attribute("nextReview", .dateAttributeType),
            attribute("totalReviews", .integer32AttributeType, defaultValue: 0),
            attribute("correctCount", .integer32AttributeType, defaultValue: 0),
            attribute("createdAt", .dateAttributeType)
        ]

        logEntity.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("cardId", .UUIDAttributeType),
            attribute("quality", .integer32AttributeType),
            attribute("mode", .stringAttributeType, optional: true),
            attribute("inverted", .booleanAttributeType, defaultValue: false),
            attribute("reviewedAt", .dateAttributeType)
        ]

        statsEntity.properties = [
            attribute("totalXP", .integer32AttributeType, defaultValue: 0),
            attribute("currentStreak", .integer32AttributeType, defaultValue: 0),
            attribute("longestStreak", .integer32AttributeType, defaultValue: 0),
            attribute("lastStudyDate", .stringAttributeType, optional: true),
            attribute("achievements", .stringAttributeType, optional: true)
        ]

        // Deck <-> Card relationship
        let deckToCards = NSRelationshipDescription()
        deckToCards.name = "cards"
        deckToCards.destinationEntity = cardEntity
        deckToCards.isOptional = true
        deckToCards.deleteRule = .cascadeDeleteRule
        deckToCards.maxCount = 0

        let cardToDeck = NSRelationshipDescription()
        cardToDeck.name = "deck"
        cardToDeck.destinationEntity = deckEntity
        cardToDeck.isOptional = true
        cardToDeck.deleteRule = .nullifyDeleteRule
        cardToDeck.maxCount = 1

        deckToCards.inverseRelationship = cardToDeck
        cardToDeck.inverseRelationship = deckToCards

        deckEntity.properties.append(deckToCards)
        cardEntity.properties.append(cardToDeck)

        model.entities = [deckEntity, cardEntity, logEntity, statsEntity]
        return model
    }

    private static func attribute(_ name: String, _ type: NSAttributeType,
                                   optional: Bool = false, defaultValue: Any? = nil) -> NSAttributeDescription {
        let attr = NSAttributeDescription()
        attr.name = name
        attr.attributeType = type
        attr.isOptional = optional
        if let dv = defaultValue { attr.defaultValue = dv }
        return attr
    }
}
