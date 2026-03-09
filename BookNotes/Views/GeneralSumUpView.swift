import SwiftUI
import CoreData

struct GeneralSumUpView: View {

    @ObservedObject var book: Book

    private var sortedChapters: [Chapter] {
        PersistenceController.shared.sortedChapters(for: book)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(sortedChapters) { chapter in
                    chapterSection(chapter)
                }
            }
            .padding()
        }
        .navigationTitle(book.title ?? "Summary")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Subviews

    private func chapterSection(_ chapter: Chapter) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(chapter.title ?? "Untitled")
                .font(.headline)

            Divider()

            if let data = chapter.noteData {
                let attributedString = RichTextEditor.unarchiveAttributedString(from: data)
                if attributedString.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    noNotesPlaceholder
                } else {
                    AttributedTextView(attributedString: attributedString)
                        .frame(minHeight: 40)
                }
            } else {
                noNotesPlaceholder
            }
        }
    }

    private var noNotesPlaceholder: some View {
        Text("No notes yet")
            .foregroundStyle(.secondary)
            .italic()
    }
}

// MARK: - Read-Only Attributed Text View

private struct AttributedTextView: UIViewRepresentable {

    let attributedString: NSAttributedString

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.isEditable = false
        textView.isScrollEnabled = false
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.attributedText = attributedString
        textView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        textView.attributedText = attributedString
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let request: NSFetchRequest<Book> = Book.fetchRequest()
    let books = (try? context.fetch(request)) ?? []

    NavigationStack {
        GeneralSumUpView(book: books.first!)
    }
    .environment(\.managedObjectContext, context)
}
