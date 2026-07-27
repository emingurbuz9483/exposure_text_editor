import AppKit

/// A quick reference for every shortcut the editor responds to.
final class ShortcutsPanel: NSWindowController {

    private typealias Row = (keys: String, action: String)

    private static let sections: [(String, [Row])] = [
        ("File", [
            ("⌘N", "New document"),
            ("⌘O", "Open any file"),
            ("⌘S", "Save"),
            ("⇧⌘S", "Save As — pick file type"),
            ("⌘P", "Print"),
            ("⌘W", "Close"),
        ]),
        ("Editing", [
            ("⌘Z", "Undo"),
            ("⇧⌘Z", "Redo"),
            ("⌘X / ⌘C / ⌘V", "Cut / Copy / Paste"),
            ("⌥⇧⌘V", "Paste and match style"),
            ("⌘A", "Select all"),
            ("⌘F", "Find"),
            ("⌘G / ⇧⌘G", "Find next / previous"),
        ]),
        ("Formatting", [
            ("⌘B", "Bold"),
            ("⌘I", "Italic"),
            ("⌘U", "Underline"),
            ("⌥⌘1", "Title"),
            ("⌥⌘2", "Heading"),
            ("⌥⌘3", "Subheading"),
            ("⌥⌘0", "Body"),
            ("⌘{ / ⌘| / ⌘}", "Align left / centre / right"),
        ]),
        ("Indentation", [
            ("Tab", "Indent the line, or insert a tab stop mid-line"),
            ("⇧Tab", "Outdent the line"),
            ("⌘]", "Increase indent"),
            ("⌘[", "Decrease indent"),
        ]),
        ("Images", [
            ("⇧⌘I", "Insert image"),
            ("Drag / ⌘V", "Drop or paste an image straight into the page"),
            ("Click", "Select an image — then drag the corner handle to resize"),
            ("⌘+ / ⌘=", "Larger"),
            ("⌘-", "Smaller"),
            ("Format ▸ Image", "Fit to page width, or back to actual size"),
        ]),
        ("View", [
            ("⌃⌘N", "Night Paper"),
            ("⌃⌘F", "Full screen"),
            ("⌘/", "This list"),
        ]),
    ]

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 560),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false)
        window.title = "Keyboard Shortcuts"
        window.isReleasedWhenClosed = false
        self.init(window: window)

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
        stack.translatesAutoresizingMaskIntoConstraints = false

        for (title, rows) in ShortcutsPanel.sections {
            stack.addArrangedSubview(ShortcutsPanel.sectionHeader(title))
            for row in rows {
                stack.addArrangedSubview(ShortcutsPanel.rowView(row))
            }
            stack.setCustomSpacing(18, after: stack.arrangedSubviews.last!)
        }

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let documentView = NSView()
        documentView.translatesAutoresizingMaskIntoConstraints = false
        documentView.addSubview(stack)
        scrollView.documentView = documentView

        let content = NSView()
        content.addSubview(scrollView)
        window.contentView = content

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: content.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: content.bottomAnchor),

            documentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            stack.topAnchor.constraint(equalTo: documentView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: documentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: documentView.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: documentView.bottomAnchor),
        ])

        window.center()
    }

    private static func sectionHeader(_ title: String) -> NSView {
        let label = NSTextField(labelWithString: title.uppercased())
        label.font = NSFont.systemFont(ofSize: 10, weight: .semibold)
        label.textColor = .tertiaryLabelColor
        return label
    }

    private static func rowView(_ row: Row) -> NSView {
        let keys = NSTextField(labelWithString: row.keys)
        keys.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .medium)
        keys.textColor = .labelColor
        keys.alignment = .right
        keys.translatesAutoresizingMaskIntoConstraints = false
        keys.widthAnchor.constraint(equalToConstant: 108).isActive = true

        let action = NSTextField(labelWithString: row.action)
        action.font = NSFont.systemFont(ofSize: 12)
        action.textColor = .secondaryLabelColor
        action.lineBreakMode = .byWordWrapping

        let stack = NSStackView(views: [keys, action])
        stack.orientation = .horizontal
        stack.alignment = .firstBaseline
        stack.spacing = 14
        return stack
    }
}
