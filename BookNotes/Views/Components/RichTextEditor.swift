import SwiftUI
import UIKit
import PhotosUI

struct RichTextEditor: UIViewRepresentable {

    @Binding var noteData: Data?

    func makeCoordinator() -> Coordinator {
        Coordinator(noteData: $noteData)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.allowsEditingTextAttributes = true
        textView.font = .systemFont(ofSize: 16)
        textView.isEditable = true
        textView.isScrollEnabled = true
        textView.dataDetectorTypes = []
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
        textView.backgroundColor = .systemBackground

        context.coordinator.textView = textView

        // Load existing content
        if let data = noteData {
            textView.attributedText = Self.unarchiveAttributedString(from: data)
        }

        // Set up formatting toolbar as inputAccessoryView
        textView.inputAccessoryView = FormattingToolbar.createToolbar(for: textView, coordinator: context.coordinator)

        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        // Only update if the data changed externally (not from our own editing)
        guard !context.coordinator.isEditing else { return }

        if let data = noteData {
            let newText = Self.unarchiveAttributedString(from: data)
            if textView.attributedText.string != newText.string {
                textView.attributedText = newText
            }
        } else if !textView.text.isEmpty {
            textView.attributedText = NSAttributedString(string: "")
        }
    }

    // MARK: - Archiving Helpers

    static func archiveAttributedString(_ attributedString: NSAttributedString) -> Data? {
        try? NSKeyedArchiver.archivedData(
            withRootObject: attributedString,
            requiringSecureCoding: false
        )
    }

    static func unarchiveAttributedString(from data: Data) -> NSAttributedString {
        (try? NSKeyedUnarchiver.unarchivedObject(
            ofClass: NSAttributedString.self,
            from: data
        )) ?? NSAttributedString(string: "")
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, UITextViewDelegate, PHPickerViewControllerDelegate {
        var noteData: Binding<Data?>
        var isEditing = false
        weak var textView: UITextView?

        init(noteData: Binding<Data?>) {
            self.noteData = noteData
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            isEditing = true
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            isEditing = false
            saveContent(from: textView)
        }

        func textViewDidChange(_ textView: UITextView) {
            saveContent(from: textView)
        }

        private func saveContent(from textView: UITextView) {
            noteData.wrappedValue = RichTextEditor.archiveAttributedString(textView.attributedText)
        }

        // MARK: - Formatting Actions

        func toggleBold() {
            guard let textView else { return }
            toggleTrait(.traitBold, on: textView)
        }

        func toggleItalic() {
            guard let textView else { return }
            toggleTrait(.traitItalic, on: textView)
        }

        func toggleUnderline() {
            guard let textView else { return }
            let range = textView.selectedRange

            if range.length > 0 {
                let mutable = NSMutableAttributedString(attributedString: textView.attributedText)
                let existing = mutable.attribute(.underlineStyle, at: range.location, effectiveRange: nil) as? Int ?? 0
                let newValue: Int = existing == 0 ? NSUnderlineStyle.single.rawValue : 0
                mutable.addAttribute(.underlineStyle, value: newValue, range: range)
                textView.attributedText = mutable
                textView.selectedRange = range
            } else {
                var attrs = textView.typingAttributes
                let existing = attrs[.underlineStyle] as? Int ?? 0
                attrs[.underlineStyle] = existing == 0 ? NSUnderlineStyle.single.rawValue : 0
                textView.typingAttributes = attrs
            }
            saveContent(from: textView)
        }

        func insertBullet() {
            guard let textView else { return }
            let insertion = "\n\u{2022} "
            textView.insertText(insertion)
            saveContent(from: textView)
        }

        func presentImagePicker() {
            guard let textView else { return }
            var config = PHPickerConfiguration()
            config.filter = .images
            config.selectionLimit = 1

            let picker = PHPickerViewController(configuration: config)
            picker.delegate = self

            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let root = scene.windows.first?.rootViewController {
                var topVC = root
                while let presented = topVC.presentedViewController {
                    topVC = presented
                }
                topVC.present(picker, animated: true)
            }
        }

        // MARK: - PHPickerViewControllerDelegate

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else { return }

            provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                guard let image = object as? UIImage, let self, let textView = self.textView else { return }

                // Scale image to fit text view width
                let maxWidth = textView.textContainer.size.width - 16
                let scale = min(1, maxWidth / image.size.width)
                let scaledSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

                let attachment = NSTextAttachment()
                attachment.image = image
                attachment.bounds = CGRect(origin: .zero, size: scaledSize)

                let attrString = NSAttributedString(attachment: attachment)

                DispatchQueue.main.async {
                    let mutable = NSMutableAttributedString(attributedString: textView.attributedText)
                    let loc = textView.selectedRange.location
                    mutable.insert(attrString, at: loc)
                    mutable.insert(NSAttributedString(string: "\n"), at: loc + 1)
                    textView.attributedText = mutable
                    self.saveContent(from: textView)
                }
            }
        }

        // MARK: - Trait Toggle Helper

        private func toggleTrait(_ trait: UIFontDescriptor.SymbolicTraits, on textView: UITextView) {
            let range = textView.selectedRange

            if range.length > 0 {
                let mutable = NSMutableAttributedString(attributedString: textView.attributedText)
                mutable.enumerateAttribute(.font, in: range, options: []) { value, subRange, _ in
                    guard let font = value as? UIFont else { return }
                    let descriptor = font.fontDescriptor
                    let hasTrait = descriptor.symbolicTraits.contains(trait)
                    if hasTrait {
                        if let newDesc = descriptor.withSymbolicTraits(descriptor.symbolicTraits.subtracting(trait)) {
                            mutable.addAttribute(.font, value: UIFont(descriptor: newDesc, size: font.pointSize), range: subRange)
                        }
                    } else {
                        if let newDesc = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(trait)) {
                            mutable.addAttribute(.font, value: UIFont(descriptor: newDesc, size: font.pointSize), range: subRange)
                        }
                    }
                }
                textView.attributedText = mutable
                textView.selectedRange = range
            } else {
                var attrs = textView.typingAttributes
                let font = (attrs[.font] as? UIFont) ?? .systemFont(ofSize: 16)
                let descriptor = font.fontDescriptor
                let hasTrait = descriptor.symbolicTraits.contains(trait)
                if hasTrait {
                    if let newDesc = descriptor.withSymbolicTraits(descriptor.symbolicTraits.subtracting(trait)) {
                        attrs[.font] = UIFont(descriptor: newDesc, size: font.pointSize)
                    }
                } else {
                    if let newDesc = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(trait)) {
                        attrs[.font] = UIFont(descriptor: newDesc, size: font.pointSize)
                    }
                }
                textView.typingAttributes = attrs
            }
            saveContent(from: textView)
        }
    }
}
