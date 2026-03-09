import CoreData

struct PersistenceController {

    // MARK: - Shared Instance

    static let shared = PersistenceController()

    // MARK: - Preview Instance (in-memory)

    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext

        let sampleBook = controller.createBook(
            title: "Sample Book",
            chapters: ["Introduction", "Getting Started", "Advanced Topics"],
            context: context
        )

        return controller
    }()

    // MARK: - Container

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "BookNotes")

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    // MARK: - Helpers

    @discardableResult
    func createBook(title: String, chapters: [String], context: NSManagedObjectContext) -> Book {
        let book = Book(context: context)
        book.id = UUID()
        book.title = title
        book.createdAt = Date()

        for (index, chapterTitle) in chapters.enumerated() {
            let chapter = Chapter(context: context)
            chapter.id = UUID()
            chapter.title = chapterTitle
            chapter.orderIndex = Int16(index)
            chapter.createdAt = Date()
            chapter.book = book
        }

        saveContext(context)
        return book
    }

    @discardableResult
    func addChapter(to book: Book, title: String, context: NSManagedObjectContext) -> Chapter {
        let maxIndex: Int16 = sortedChapters(for: book).last?.orderIndex ?? -1

        let chapter = Chapter(context: context)
        chapter.id = UUID()
        chapter.title = title
        chapter.orderIndex = maxIndex + 1
        chapter.createdAt = Date()
        chapter.book = book

        saveContext(context)
        return chapter
    }

    func deleteBook(_ book: Book, context: NSManagedObjectContext) {
        context.delete(book)
        saveContext(context)
    }

    func deleteChapter(_ chapter: Chapter, context: NSManagedObjectContext) {
        context.delete(chapter)
        saveContext(context)
    }

    func saveContext(_ context: NSManagedObjectContext) {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
    }

    func sortedChapters(for book: Book) -> [Chapter] {
        guard let chapters = book.chapters as? Set<Chapter> else { return [] }
        return chapters.sorted { $0.orderIndex < $1.orderIndex }
    }
}
