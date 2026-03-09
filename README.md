# BookNotes

An iOS app for organizing your book reading notes. Photograph a book's table of contents, let AI extract the chapter titles, then take rich-text notes for each chapter.

## Features

### AI-Powered Chapter Extraction
- Photograph up to 2 pages of a book's table of contents
- Claude AI analyzes the images and extracts chapter titles automatically
- Chapters are created in order, ready for note-taking

### Rich Text Note-Taking
- Full rich-text editor for each chapter
- **Bold**, *italic*, and underline formatting
- Bullet point lists
- Inline image insertion from your photo library
- Notes auto-save when you leave the editor

### General Summary View
- Read-only merged view of all your chapter notes in sequence
- Each chapter is separated by its title header
- Quickly review everything you've written about a book in one scroll

### Book & Chapter Management
- Create books from photographed table of contents or manually
- Add, edit, and delete chapters at any time
- Reorder chapters by index
- Swipe-to-delete books and chapters

### Settings
- Configure your own Claude API key for chapter extraction
- Secure input with visibility toggle

## Tech Stack

- **SwiftUI** — primary UI framework
- **Core Data** — local persistence for books, chapters, and rich-text notes
- **UIKit** — `UITextView` integration for rich text editing and attributed string rendering
- **PhotosUI** — native photo picker for table of contents images and inline note images
- **Claude API** — vision-based chapter title extraction from photographs
- **XcodeGen** — declarative Xcode project generation

No external dependencies — built entirely with Apple frameworks.

## Requirements

- iOS 17.0+
- Xcode 15.0+
- A Claude API key (set in Settings within the app)

## Setup

```bash
# Generate Xcode project
xcodegen

# Open in Xcode
open BookNotes.xcodeproj
```

Set your development team in Xcode signing settings, then build and run.

## Project Structure

```
BookNotes/
├── BookNotesApp.swift              # App entry point
├── Models/
│   ├── Persistence.swift           # Core Data stack & CRUD operations
│   └── BookNotes.xcdatamodeld      # Data model (Book, Chapter entities)
├── Services/
│   ├── APIKeyManager.swift         # Claude API key storage
│   └── ClaudeAPIService.swift      # Chapter extraction via Claude vision API
└── Views/
    ├── HomeView.swift              # Book list (main screen)
    ├── NewBookView.swift           # Create book with photo extraction
    ├── BookView.swift              # Chapter list for a book
    ├── ChapterEditorView.swift     # Rich text note editor
    ├── GeneralSumUpView.swift      # Read-only merged chapter notes
    ├── SettingsView.swift          # API key configuration
    └── Components/
        ├── RichTextEditor.swift    # UITextView wrapper with formatting
        └── FormattingToolbar.swift # Keyboard accessory toolbar
```

## Data Model

- **Book** — `id`, `title`, `createdAt`, one-to-many relationship to chapters (cascade delete)
- **Chapter** — `id`, `title`, `orderIndex`, `noteData` (archived `NSAttributedString`), `createdAt`, belongs to a book

## License

MIT
