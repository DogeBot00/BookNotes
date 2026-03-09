import SwiftUI
import CoreData

struct HomeView: View {

    @Environment(\.managedObjectContext) private var viewContext

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Book.createdAt, ascending: false)],
        animation: .default
    )
    private var books: FetchedResults<Book>

    @State private var showingNewBook = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if books.isEmpty {
                    emptyState
                } else {
                    bookList
                }
            }
            .navigationTitle("BookNotes")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewBook = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingNewBook) {
                NewBookView()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    // MARK: - Subviews

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Books", systemImage: "books.vertical")
        } description: {
            Text("Add your first book to start taking notes.")
        } actions: {
            Button("Add Book") {
                showingNewBook = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var bookList: some View {
        List {
            ForEach(books) { book in
                NavigationLink(value: book) {
                    bookRow(book)
                }
            }
            .onDelete(perform: deleteBooks)
        }
        .navigationDestination(for: Book.self) { book in
            BookView(book: book)
        }
    }

    private func bookRow(_ book: Book) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(book.title ?? "Untitled")
                .font(.headline)

            HStack {
                let count = book.chapters?.count ?? 0
                Text("\(count) chapter\(count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                if let date = book.createdAt {
                    Text(date, style: .date)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Actions

    private func deleteBooks(at offsets: IndexSet) {
        for index in offsets {
            PersistenceController.shared.deleteBook(books[index], context: viewContext)
        }
    }
}

#Preview {
    HomeView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
