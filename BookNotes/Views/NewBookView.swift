import SwiftUI
import PhotosUI

struct NewBookView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var bookTitle = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage] = []
    @State private var chapters: [String] = []
    @State private var newChapterName = ""
    @State private var isExtracting = false
    @State private var errorMessage: String?
    @State private var showingError = false

    private var canCreate: Bool {
        !bookTitle.trimmingCharacters(in: .whitespaces).isEmpty && !chapters.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                titleSection
                photosSection
                chaptersSection
            }
            .navigationTitle("New Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createBook() }
                        .disabled(!canCreate)
                        .bold()
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "An unknown error occurred.")
            }
            .onChange(of: selectedPhotos) {
                Task { await loadImages() }
            }
        }
    }

    // MARK: - Sections

    private var titleSection: some View {
        Section("Book Title") {
            TextField("Enter book title", text: $bookTitle)
                .textInputAutocapitalization(.words)
        }
    }

    private var photosSection: some View {
        Section {
            PhotosPicker(
                selection: $selectedPhotos,
                maxSelectionCount: 2,
                matching: .images
            ) {
                Label(
                    selectedImages.isEmpty ? "Select Table of Contents Photos" : "\(selectedImages.count) photo\(selectedImages.count == 1 ? "" : "s") selected",
                    systemImage: "camera"
                )
            }

            if !selectedImages.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(selectedImages.enumerated()), id: \.offset) { _, image in
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 140)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.vertical, 4)
                }

                Button {
                    Task { await extractChapters() }
                } label: {
                    if isExtracting {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Extracting chapters...")
                        }
                    } else {
                        Label("Extract Chapters", systemImage: "text.magnifyingglass")
                    }
                }
                .disabled(isExtracting)
            }
        } header: {
            Text("Table of Contents")
        } footer: {
            Text("Take photos of the table of contents pages, then extract chapter names with AI. You can also add chapters manually below.")
        }
    }

    private var chaptersSection: some View {
        Section("Chapters") {
            ForEach(Array(chapters.enumerated()), id: \.offset) { index, chapter in
                HStack {
                    Text("\(index + 1).")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    TextField("Chapter title", text: Binding(
                        get: { chapters[index] },
                        set: { chapters[index] = $0 }
                    ))
                }
            }
            .onDelete(perform: removeChapters)

            HStack {
                TextField("Add chapter", text: $newChapterName)
                    .textInputAutocapitalization(.words)
                    .onSubmit { addManualChapter() }

                Button {
                    addManualChapter()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(.blue)
                }
                .disabled(newChapterName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - Actions

    private func loadImages() async {
        var images: [UIImage] = []
        for item in selectedPhotos {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                images.append(image)
            }
        }
        await MainActor.run {
            selectedImages = images
        }
    }

    private func extractChapters() async {
        guard !selectedImages.isEmpty else { return }
        isExtracting = true

        do {
            let service = ClaudeAPIService()
            let extracted = try await service.extractChapters(from: selectedImages)
            await MainActor.run {
                chapters = extracted
                isExtracting = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                showingError = true
                isExtracting = false
            }
        }
    }

    private func addManualChapter() {
        let trimmed = newChapterName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        chapters.append(trimmed)
        newChapterName = ""
    }

    private func removeChapters(at offsets: IndexSet) {
        chapters.remove(atOffsets: offsets)
    }

    private func createBook() {
        let title = bookTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty, !chapters.isEmpty else { return }

        PersistenceController.shared.createBook(title: title, chapters: chapters, context: viewContext)
        dismiss()
    }
}

#Preview {
    NewBookView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
