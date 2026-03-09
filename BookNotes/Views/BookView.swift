import SwiftUI
import CoreData

struct BookView: View {

    @Environment(\.managedObjectContext) private var viewContext

    @ObservedObject var book: Book

    @State private var showingAddChapter = false
    @State private var newChapterTitle = ""

    private var sortedChapters: [Chapter] {
        PersistenceController.shared.sortedChapters(for: book)
    }

    var body: some View {
        List {
            generalSumUpLink
            chaptersList
        }
        .navigationTitle(book.title ?? "Untitled")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddChapter = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .alert("Add Chapter", isPresented: $showingAddChapter) {
            TextField("Chapter title", text: $newChapterTitle)
            Button("Add") { addChapter() }
            Button("Cancel", role: .cancel) { newChapterTitle = "" }
        } message: {
            Text("Enter a title for the new chapter.")
        }
    }

    // MARK: - Subviews

    private var generalSumUpLink: some View {
        Section {
            NavigationLink {
                GeneralSumUpView(book: book)
            } label: {
                Label("General Sum Up", systemImage: "doc.text.magnifyingglass")
            }
        }
    }

    private var chaptersList: some View {
        Section("Chapters") {
            if sortedChapters.isEmpty {
                Text("No chapters yet")
                    .foregroundStyle(.secondary)
                    .italic()
            } else {
                ForEach(sortedChapters) { chapter in
                    NavigationLink {
                        ChapterEditorView(chapter: chapter)
                    } label: {
                        chapterRow(chapter)
                    }
                }
                .onDelete(perform: deleteChapters)
            }
        }
    }

    private func chapterRow(_ chapter: Chapter) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(chapter.title ?? "Untitled")
                .font(.body)

            if let preview = notePreview(for: chapter) {
                Text(preview)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Helpers

    private func notePreview(for chapter: Chapter) -> String? {
        guard let data = chapter.noteData else { return nil }
        let attrString = RichTextEditor.unarchiveAttributedString(from: data)
        let plain = attrString.string.trimmingCharacters(in: .whitespacesAndNewlines)
        return plain.isEmpty ? nil : plain
    }

    // MARK: - Actions

    private func addChapter() {
        let title = newChapterTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else {
            newChapterTitle = ""
            return
        }
        PersistenceController.shared.addChapter(to: book, title: title, context: viewContext)
        newChapterTitle = ""
    }

    private func deleteChapters(at offsets: IndexSet) {
        let chapters = sortedChapters
        for index in offsets {
            PersistenceController.shared.deleteChapter(chapters[index], context: viewContext)
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let request: NSFetchRequest<Book> = Book.fetchRequest()
    let books = (try? context.fetch(request)) ?? []

    NavigationStack {
        BookView(book: books.first!)
    }
    .environment(\.managedObjectContext, context)
}
