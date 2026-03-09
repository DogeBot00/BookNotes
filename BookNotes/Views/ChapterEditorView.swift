import SwiftUI
import CoreData

struct ChapterEditorView: View {

    @Environment(\.managedObjectContext) private var viewContext

    @ObservedObject var chapter: Chapter

    var body: some View {
        RichTextEditor(noteData: $chapter.noteData)
            .navigationTitle(chapter.title ?? "Untitled")
            .navigationBarTitleDisplayMode(.inline)
            .onDisappear {
                PersistenceController.shared.saveContext(viewContext)
            }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let request: NSFetchRequest<Chapter> = Chapter.fetchRequest()
    let chapters = (try? context.fetch(request)) ?? []

    NavigationStack {
        ChapterEditorView(chapter: chapters.first!)
    }
    .environment(\.managedObjectContext, context)
}
