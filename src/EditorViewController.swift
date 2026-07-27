import AppKit

/// Hosts the writing surface and the status bar, and keeps both in step with
/// the document.
final class EditorViewController: NSViewController, NSTextViewDelegate, NSMenuItemValidation {

    private(set) var textView: EditorTextView!
    /// Held directly rather than read back off the text view, so swapping the
    /// document's storage in can never silently do nothing.
    private var layoutManager: NSLayoutManager!
    private var scrollView: NSScrollView!
    private var statusBar: NSVisualEffectView!
    private var leftStatusLabel: NSTextField!
    private var rightStatusLabel: NSTextField!

    /// Raised whenever the caret moves or the text changes, so the toolbar can
    /// reflect the formatting under the cursor.
    var onEditorStateChange: (() -> Void)?

    private var editorDocument: Document? { representedObject as? Document }

    private static let nightPaperKey = "NightPaper"

    var isNightPaper: Bool {
        get { UserDefaults.standard.bool(forKey: EditorViewController.nightPaperKey) }
        set {
            UserDefaults.standard.set(newValue, forKey: EditorViewController.nightPaperKey)
            applyPaperAppearance()
        }
    }

    // MARK: - View construction

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 900, height: 640))
        root.autoresizingMask = [.width, .height]
        view = root
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildTextView()
        buildStatusBar()
        applyPaperAppearance()
    }

    private func buildTextView() {
        scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = Theme.paperColor
        view.addSubview(scrollView)

        // TextKit 1 stack, built explicitly so the document owns the storage and
        // every window on the document shares one undo history.
        //
        // Order matters: storage → layout manager → container → text view. An
        // NSLayoutManager with no text storage is an incomplete stack, and
        // NSTextView then reports a nil `layoutManager` and refuses to edit.
        // The placeholder storage is swapped for the document's in `attach`.
        let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        container.heightTracksTextView = false

        layoutManager = NSLayoutManager()
        NSTextStorage().addLayoutManager(layoutManager)
        layoutManager.addTextContainer(container)

        textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 900, height: 640),
                                  textContainer: container)
        textView.delegate = self
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = true
        textView.importsGraphics = true          // paste and drag images in
        textView.allowsImageEditing = true
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.backgroundColor = Theme.paperColor
        textView.insertionPointColor = Theme.documentTextColor
        textView.defaultParagraphStyle = TextStyle.baseParagraphStyle
        textView.typingAttributes = TextStyle.defaultTypingAttributes
        textView.registerForDraggedTypes([.fileURL, .tiff, .png])

        scrollView.documentView = textView

        // Recompute the side padding whenever the window resizes so the writing
        // column stays centred and never grows past a comfortable measure.
        scrollView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateTextInsets),
            name: NSView.frameDidChangeNotification,
            object: scrollView)
    }

    private func buildStatusBar() {
        statusBar = NSVisualEffectView()
        statusBar.translatesAutoresizingMaskIntoConstraints = false
        statusBar.material = .titlebar
        statusBar.blendingMode = .withinWindow
        statusBar.state = .followsWindowActiveState
        view.addSubview(statusBar)

        leftStatusLabel = EditorViewController.makeStatusLabel(alignment: .left)
        rightStatusLabel = EditorViewController.makeStatusLabel(alignment: .right)
        statusBar.addSubview(leftStatusLabel)
        statusBar.addSubview(rightStatusLabel)

        let separator = NSBox()
        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.boxType = .separator
        statusBar.addSubview(separator)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: statusBar.topAnchor),

            statusBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            statusBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            statusBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            statusBar.heightAnchor.constraint(equalToConstant: 24),

            separator.topAnchor.constraint(equalTo: statusBar.topAnchor),
            separator.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor),

            leftStatusLabel.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor, constant: 12),
            leftStatusLabel.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),
            rightStatusLabel.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor, constant: -12),
            rightStatusLabel.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),
            rightStatusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leftStatusLabel.trailingAnchor, constant: 12),
        ])
    }

    private static func makeStatusLabel(alignment: NSTextAlignment) -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = Theme.statusFont
        label.textColor = Theme.statusColor
        label.alignment = alignment
        label.lineBreakMode = .byTruncatingMiddle
        return label
    }

    // MARK: - Document wiring

    override var representedObject: Any? {
        didSet {
            guard isViewLoaded, let document = editorDocument else { return }
            attach(document)
        }
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        if let document = editorDocument {
            attach(document)
        }
        view.window?.makeFirstResponder(textView)
        updateTextInsets()
    }

    private var attachedDocument: Document?

    private func attach(_ document: Document) {
        guard attachedDocument !== document else { return }
        attachedDocument = document

        textView.document = document
        textView.onImageInserted = { [weak self] in
            document.noteImageInserted()
            self?.refreshStatus()
        }

        // Swap the layout manager onto the document's storage. This is what
        // makes the text view show and edit this document's content.
        layoutManager.textStorage?.removeLayoutManager(layoutManager)
        document.textStorage.addLayoutManager(layoutManager)

        if document.textStorage.length == 0 {
            textView.typingAttributes = TextStyle.defaultTypingAttributes
        } else {
            // Start typing in whatever style the document opens in.
            textView.setSelectedRange(NSRange(location: 0, length: 0))
        }

        document.onStateChange = { [weak self] in self?.refreshStatus() }
        refreshStatus()
        updateTextInsets()
        onEditorStateChange?()
    }

    // MARK: - Layout

    override func viewDidLayout() {
        super.viewDidLayout()
        updateTextInsets()
    }

    /// Keeps the text view at least as tall as the visible page, so clicking
    /// anywhere on the white area puts the caret in the document rather than
    /// landing on the empty clip view behind a short text view.
    private func syncTextViewHeight() {
        guard let textView, let scrollView else { return }
        let visibleHeight = scrollView.contentSize.height
        guard visibleHeight > 0 else { return }
        if textView.minSize.height != visibleHeight {
            textView.minSize = NSSize(width: 0, height: visibleHeight)
        }
        if textView.frame.height < visibleHeight {
            textView.setFrameSize(NSSize(width: textView.frame.width, height: visibleHeight))
        }
    }

    @objc private func updateTextInsets() {
        guard let textView, let scrollView else { return }
        let available = scrollView.contentSize.width
        let columnWidth = min(Theme.maxTextWidth, max(240, available - 2 * Theme.minSidePadding))
        let inset = max(Theme.minSidePadding, (available - columnWidth) / 2)
        let newInset = NSSize(width: inset, height: Theme.verticalPadding)
        if textView.textContainerInset != newInset {
            textView.textContainerInset = newInset
        }
        syncTextViewHeight()
    }

    /// Night Paper dims the page for late-night writing. It only changes how
    /// the page is drawn — the black-on-white text written to disk is untouched.
    private func applyPaperAppearance() {
        let night = isNightPaper
        let appearance = NSAppearance(named: night ? .darkAqua : .aqua)
        scrollView.appearance = appearance
        textView.appearance = appearance
        textView.usesAdaptiveColorMappingForDarkAppearance = night
        let background: NSColor = night ? NSColor(white: 0.13, alpha: 1) : Theme.paperColor
        textView.backgroundColor = background
        scrollView.backgroundColor = background
        textView.insertionPointColor = night ? .white : Theme.documentTextColor
        textView.needsDisplay = true
    }

    @objc func toggleNightPaper(_ sender: Any?) {
        isNightPaper.toggle()
    }

    // MARK: - Status bar

    func refreshStatus() {
        guard isViewLoaded, let document = editorDocument else { return }

        var left = document.format.displayName
        if !document.format.supportsFormatting {
            left += " — formatting won't be saved in this file type"
        } else if document.hasUnstorableImages {
            left += " — save as .rtfd to keep images"
        }
        leftStatusLabel.stringValue = left
        leftStatusLabel.textColor = document.hasUnstorableImages ? .systemOrange : Theme.statusColor

        let text = textView.string
        let words = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
        let characters = text.count

        let saveText: String
        switch document.saveState {
        case .clean: saveText = document.fileURL == nil ? "Draft" : "All changes saved"
        case .edited: saveText = "Saving soon…"
        case .saving: saveText = "Saving…"
        case .savedJustNow: saveText = "Saved"
        }

        rightStatusLabel.stringValue = "\(words) words · \(characters) characters · \(saveText)"
    }

    // MARK: - NSTextViewDelegate

    func undoManager(for view: NSTextView) -> UndoManager? {
        editorDocument?.undoManager
    }

    func textDidChange(_ notification: Notification) {
        refreshStatus()
        onEditorStateChange?()
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        onEditorStateChange?()
    }

    func textViewDidChangeTypingAttributes(_ notification: Notification) {
        onEditorStateChange?()
    }

    /// Accept an image file dropped onto the text view as an inline image
    /// rather than as a filename.
    func textView(_ view: NSTextView,
                  writablePasteboardTypesFor cell: any NSTextAttachmentCellProtocol,
                  at charIndex: Int) -> [NSPasteboard.PasteboardType] {
        [.tiff]
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(toggleNightPaper(_:)) {
            item.state = isNightPaper ? .on : .off
            return true
        }
        return true
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
