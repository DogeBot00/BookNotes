import UIKit

enum FormattingToolbar {

    static func createToolbar(
        for textView: UITextView,
        coordinator: RichTextEditor.Coordinator
    ) -> UIToolbar {
        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 44))
        toolbar.barStyle = .default
        toolbar.isTranslucent = true

        let bold = UIBarButtonItem(
            image: UIImage(systemName: "bold"),
            style: .plain,
            target: coordinator,
            action: #selector(RichTextEditor.Coordinator.boldTapped)
        )

        let italic = UIBarButtonItem(
            image: UIImage(systemName: "italic"),
            style: .plain,
            target: coordinator,
            action: #selector(RichTextEditor.Coordinator.italicTapped)
        )

        let underline = UIBarButtonItem(
            image: UIImage(systemName: "underline"),
            style: .plain,
            target: coordinator,
            action: #selector(RichTextEditor.Coordinator.underlineTapped)
        )

        let bulletList = UIBarButtonItem(
            image: UIImage(systemName: "list.bullet"),
            style: .plain,
            target: coordinator,
            action: #selector(RichTextEditor.Coordinator.bulletTapped)
        )

        let insertImage = UIBarButtonItem(
            image: UIImage(systemName: "photo"),
            style: .plain,
            target: coordinator,
            action: #selector(RichTextEditor.Coordinator.imageTapped)
        )

        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let doneButton = UIBarButtonItem(barButtonSystemItem: .done, target: coordinator, action: #selector(RichTextEditor.Coordinator.doneTapped))

        toolbar.items = [bold, italic, underline, bulletList, insertImage, flexSpace, doneButton]

        return toolbar
    }
}

// MARK: - Obj-C Selectors for toolbar buttons

extension RichTextEditor.Coordinator {

    @objc func boldTapped() {
        toggleBold()
    }

    @objc func italicTapped() {
        toggleItalic()
    }

    @objc func underlineTapped() {
        toggleUnderline()
    }

    @objc func bulletTapped() {
        insertBullet()
    }

    @objc func imageTapped() {
        presentImagePicker()
    }

    @objc func doneTapped() {
        textView?.resignFirstResponder()
    }
}
