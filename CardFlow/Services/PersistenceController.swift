// PersistenceController.swift
// Core Data stack with in-memory store support for previews

internal import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let ctx = controller.container.viewContext

        let deck = CDDeck(context: ctx)
        deck.id = UUID()
        deck.name = "English \u{2192} Russian"
        deck.desc_ = "Core vocabulary"
        deck.color = "#7c6cf0"
        deck.frontLang = "en-US"
        deck.backLang = "ru-RU"
        deck.createdAt = Date()

        let words = [("apple", "\u{044F}\u{0431}\u{043B}\u{043E}\u{043A}\u{043E}"), ("book", "\u{043A}\u{043D}\u{0438}\u{0433}\u{0430}"), ("cat", "\u{043A}\u{043E}\u{0442}"),
                     ("fire", "\u{043E}\u{0433}\u{043E}\u{043D}\u{044C}"), ("house", "\u{0434}\u{043E}\u{043C}"), ("ocean", "\u{043E}\u{043A}\u{0435}\u{0430}\u{043D}")]
        for (front, back) in words {
            let card = CDCard(context: ctx)
            card.id = UUID()
            card.front = front
            card.back = back
            card.easiness = 2.5
            card.interval = 0
            card.repetitions = 0
            card.nextReview = Date()
            card.totalReviews = 0
            card.correctCount = 0
            card.createdAt = Date()
            card.deck = deck
        }

        try? ctx.save()
        return controller
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = CoreDataModelSetup.createModel()
        container = NSPersistentContainer(name: "CardFlow", managedObjectModel: model)
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("CoreData load error: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    func save() {
        let ctx = container.viewContext
        if ctx.hasChanges {
            try? ctx.save()
        }
    }
}
