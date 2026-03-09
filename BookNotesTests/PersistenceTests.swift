import XCTest
import CoreData
@testable import BookNotes

final class PersistenceTests: XCTestCase {

    var controller: PersistenceController!
    var context: NSManagedObjectContext!

    override func setUp() {
        super.setUp()
        controller = PersistenceController(inMemory: true)
        context = controller.container.viewContext
    }

    override func tearDown() {
        context = nil
        controller = nil
        super.tearDown()
    }

    // MARK: - Create Book

    func testCreateBookSetsTitle() {
        let book = controller.createBook(
            title: "Swift Programming",
            chapters: ["Basics", "Functions", "Closures"],
            context: context
        )

        XCTAssertEqual(book.title, "Swift Programming")
        XCTAssertNotNil(book.id)
        XCTAssertNotNil(book.createdAt)
    }

    func testCreateBookCreatesCorrectNumberOfChapters() {
        let chapterTitles = ["Basics", "Functions", "Closures"]
        let book = controller.createBook(
            title: "Swift Programming",
            chapters: chapterTitles,
            context: context
        )

        let chapters = controller.sortedChapters(for: book)
        XCTAssertEqual(chapters.count, 3)
    }

    func testCreateBookChaptersHaveCorrectOrdering() {
        let chapterTitles = ["Intro", "Middle", "End"]
        let book = controller.createBook(
            title: "Test Book",
            chapters: chapterTitles,
            context: context
        )

        let chapters = controller.sortedChapters(for: book)
        for (index, chapter) in chapters.enumerated() {
            XCTAssertEqual(chapter.title, chapterTitles[index])
            XCTAssertEqual(chapter.orderIndex, Int16(index))
        }
    }

    func testCreateBookWithNoChapters() {
        let book = controller.createBook(
            title: "Empty Book",
            chapters: [],
            context: context
        )

        let chapters = controller.sortedChapters(for: book)
        XCTAssertEqual(chapters.count, 0)
    }

    // MARK: - Delete Book

    func testDeleteBookRemovesBook() {
        let book = controller.createBook(
            title: "To Delete",
            chapters: ["Ch1", "Ch2"],
            context: context
        )

        controller.deleteBook(book, context: context)

        let fetchRequest: NSFetchRequest<Book> = Book.fetchRequest()
        let books = try? context.fetch(fetchRequest)
        XCTAssertEqual(books?.count, 0)
    }

    func testDeleteBookCascadeDeletesChapters() {
        let book = controller.createBook(
            title: "To Delete",
            chapters: ["Ch1", "Ch2", "Ch3"],
            context: context
        )

        controller.deleteBook(book, context: context)

        let fetchRequest: NSFetchRequest<Chapter> = Chapter.fetchRequest()
        let chapters = try? context.fetch(fetchRequest)
        XCTAssertEqual(chapters?.count, 0)
    }

    // MARK: - Add Chapter

    func testAddChapterToExistingBook() {
        let book = controller.createBook(
            title: "Growing Book",
            chapters: ["Ch1", "Ch2"],
            context: context
        )

        let newChapter = controller.addChapter(to: book, title: "Ch3", context: context)

        let chapters = controller.sortedChapters(for: book)
        XCTAssertEqual(chapters.count, 3)
        XCTAssertEqual(newChapter.title, "Ch3")
        XCTAssertEqual(newChapter.orderIndex, 2)
        XCTAssertEqual(newChapter.book, book)
    }

    func testAddChapterToEmptyBook() {
        let book = controller.createBook(
            title: "Empty Book",
            chapters: [],
            context: context
        )

        let chapter = controller.addChapter(to: book, title: "First Chapter", context: context)

        XCTAssertEqual(chapter.orderIndex, 0)
        XCTAssertEqual(controller.sortedChapters(for: book).count, 1)
    }

    // MARK: - Delete Chapter

    func testDeleteChapterRemovesOnlyThatChapter() {
        let book = controller.createBook(
            title: "Book",
            chapters: ["Ch1", "Ch2", "Ch3"],
            context: context
        )

        let chapters = controller.sortedChapters(for: book)
        let chapterToDelete = chapters[1] // "Ch2"
        controller.deleteChapter(chapterToDelete, context: context)

        let remaining = controller.sortedChapters(for: book)
        XCTAssertEqual(remaining.count, 2)
        XCTAssertEqual(remaining[0].title, "Ch1")
        XCTAssertEqual(remaining[1].title, "Ch3")
    }

    func testDeleteChapterDoesNotDeleteBook() {
        let book = controller.createBook(
            title: "Book",
            chapters: ["Only Chapter"],
            context: context
        )

        let chapter = controller.sortedChapters(for: book).first!
        controller.deleteChapter(chapter, context: context)

        let fetchRequest: NSFetchRequest<Book> = Book.fetchRequest()
        let books = try? context.fetch(fetchRequest)
        XCTAssertEqual(books?.count, 1)
    }

    // MARK: - Sorted Chapters

    func testSortedChaptersReturnsCorrectOrder() {
        let book = controller.createBook(
            title: "Ordered Book",
            chapters: ["Alpha", "Beta", "Gamma", "Delta"],
            context: context
        )

        let sorted = controller.sortedChapters(for: book)
        XCTAssertEqual(sorted.map { $0.title }, ["Alpha", "Beta", "Gamma", "Delta"])
        XCTAssertEqual(sorted.map { $0.orderIndex }, [0, 1, 2, 3])
    }

    func testSortedChaptersForBookWithNoChaptersReturnsEmpty() {
        let book = controller.createBook(
            title: "No Chapters",
            chapters: [],
            context: context
        )

        let sorted = controller.sortedChapters(for: book)
        XCTAssertTrue(sorted.isEmpty)
    }
}
