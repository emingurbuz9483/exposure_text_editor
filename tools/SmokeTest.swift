import AppKit

// Headless checks for the parts that are easy to get subtly wrong: the
// save/load round-trip for each format, image embedding, and the tab key.
// Built and run by `./test.sh`.

// Touching NSApplication first: building windows and views requires the shared
// application to exist, even though no event loop is run here.
_ = NSApplication.shared

var failures = 0
var checks = 0

func check(_ condition: Bool, _ label: String) {
    checks += 1
    if condition {
        print("  ok   \(label)")
    } else {
        failures += 1
        print("  FAIL \(label)")
    }
}

func section(_ title: String) { print("\n\(title)") }

let tempDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
    .appendingPathComponent("exposure-editor-tests-\(UUID().uuidString)")
try! FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tempDirectory) }

// A sample image to embed.
func sampleImageData() -> Data {
    let size = NSSize(width: 1600, height: 900)   // deliberately wider than the page
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.systemTeal.setFill()
    NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

/// Builds a document with a Title paragraph, a Body paragraph, and a bold run.
func makeStyledDocument() -> Document {
    let document = Document()
    let text = NSMutableAttributedString(
        string: "Project Notes\nOrdinary body text with bold inside.\n",
        attributes: TextStyle.defaultTypingAttributes)

    let titleRange = NSRange(location: 0, length: 13)
    TextStyle.title.apply(to: document.textStorage, range: NSRange(location: 0, length: 0))
    document.textStorage.setAttributedString(text)
    TextStyle.title.apply(to: document.textStorage, range: titleRange)

    // Bold "bold" in the second line.
    let boldRange = (document.textStorage.string as NSString).range(of: "bold")
    let existing = document.textStorage.attribute(.font, at: boldRange.location, effectiveRange: nil) as! NSFont
    let bold = NSFontManager.shared.convert(existing, toHaveTrait: .boldFontMask)
    document.textStorage.addAttribute(.font, value: bold, range: boldRange)

    return document
}

/// Stands in for `EditorViewController`, which is what routes a text view's
/// undo registrations to the document in the running app.
final class TestEditorDelegate: NSObject, NSTextViewDelegate {
    let document: Document
    init(document: Document) { self.document = document }
    func undoManager(for view: NSTextView) -> UndoManager? { document.undoManager }
}

/// Builds a text view attached to the document exactly as the editor does.
func makeTextView(for document: Document) -> (EditorTextView, TestEditorDelegate) {
    let container = NSTextContainer(size: NSSize(width: 500, height: CGFloat.greatestFiniteMagnitude))
    let layoutManager = NSLayoutManager()
    layoutManager.addTextContainer(container)
    document.textStorage.addLayoutManager(layoutManager)

    let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 500, height: 400),
                                  textContainer: container)
    let delegate = TestEditorDelegate(document: document)
    textView.delegate = delegate     // returned so the caller keeps it alive
    textView.document = document
    textView.allowsUndo = true
    return (textView, delegate)
}

func save(_ document: Document, to url: URL, type: String) -> Bool {
    do {
        try document.write(to: url, ofType: type, for: .saveAsOperation, originalContentsURL: nil)
        return true
    } catch {
        print("    write error: \(error)")
        return false
    }
}

func load(_ url: URL, type: String) -> Document? {
    let document = Document()
    do {
        try document.read(from: url, ofType: type)
        return document
    } catch {
        print("    read error: \(error)")
        return nil
    }
}

// MARK: - Rich text round-trip

section("RTF round-trip (formatting survives save and open)")
do {
    let original = makeStyledDocument()
    let url = tempDirectory.appendingPathComponent("notes.rtf")
    check(save(original, to: url, type: "public.rtf"), "writes an .rtf file")

    guard let reopened = load(url, type: "public.rtf") else {
        check(false, "reopens the .rtf file"); exit(1)
    }
    check(reopened.textStorage.string == original.textStorage.string, "text is identical")
    check(reopened.format == .rtf, "format detected as rich text")

    let titleFont = reopened.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
    check(titleFont?.pointSize == TextStyle.title.pointSize, "Title keeps its 30pt size")
    check(TextStyle.detect(size: titleFont?.pointSize ?? 0) == .title, "Title style is detected on reopen")

    let boldRange = (reopened.textStorage.string as NSString).range(of: "bold")
    let boldFont = reopened.textStorage.attribute(.font, at: boldRange.location, effectiveRange: nil) as? NSFont
    let traits = NSFontManager.shared.traits(of: boldFont ?? NSFont.systemFont(ofSize: 12))
    check(traits.contains(.boldFontMask), "bold run is still bold")

    let bodyIndex = (reopened.textStorage.string as NSString).range(of: "Ordinary").location
    let bodyFont = reopened.textStorage.attribute(.font, at: bodyIndex, effectiveRange: nil) as? NSFont
    check(TextStyle.detect(size: bodyFont?.pointSize ?? 0) == .body, "Body style is detected on reopen")
}

// MARK: - Images

section("RTFD round-trip (images are embedded and scaled)")
do {
    let document = makeStyledDocument()
    let imageURL = tempDirectory.appendingPathComponent("photo.png")
    try! sampleImageData().write(to: imageURL)

    // Insert through the same path the editor uses.
    let attachment = NSTextAttachment()
    let data = try! Data(contentsOf: imageURL)
    let wrapper = FileWrapper(regularFileWithContents: data)
    wrapper.preferredFilename = "photo.png"
    attachment.fileWrapper = wrapper
    attachment.image = NSImage(data: data)
    document.textStorage.append(NSAttributedString(attachment: attachment))

    check(document.containsAttachments, "document reports it contains an image")

    document.normalizeAttachments()
    let maxWidth = Theme.maxTextWidth - 2 * Theme.minSidePadding
    check(attachment.bounds.width <= maxWidth + 0.5,
          "1600px image is scaled down to the page width (\(Int(attachment.bounds.width))pt)")
    check(attachment.bounds.height > 0, "scaled image keeps a sensible height")

    let url = tempDirectory.appendingPathComponent("illustrated.rtfd")
    check(save(document, to: url, type: "com.apple.rtfd"), "writes an .rtfd package")
    var isDirectory: ObjCBool = false
    _ = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
    check(isDirectory.boolValue, ".rtfd is written as a package directory")

    guard let reopened = load(url, type: "com.apple.rtfd") else {
        check(false, "reopens the .rtfd package"); exit(1)
    }
    check(reopened.containsAttachments, "image survives the round-trip")
    check(reopened.format == .rtfd, "format detected as rich text with images")

    // The reopened attachment should also be constrained to the page.
    var reopenedWidth: CGFloat = 0
    reopened.textStorage.enumerateAttribute(
        .attachment,
        in: NSRange(location: 0, length: reopened.textStorage.length),
        options: []) { value, _, _ in
            if let found = value as? NSTextAttachment { reopenedWidth = found.bounds.width }
        }
    check(reopenedWidth > 0 && reopenedWidth <= maxWidth + 0.5,
          "reopened image is constrained to the page (\(Int(reopenedWidth))pt)")
}

// MARK: - Plain text, any file type

section("Plain text (any file extension)")
for name in ["notes.txt", "README.md", "script.py", "data.json", "LICENSE"] {
    let document = Document()
    let body = "line one\n\tindented line\nşğüöçİ unicode\n"
    document.textStorage.setAttributedString(
        NSAttributedString(string: body, attributes: TextStyle.defaultTypingAttributes))

    let url = tempDirectory.appendingPathComponent(name)
    let wrote = save(document, to: url, type: "public.plain-text")
    let reopened = load(url, type: "public.plain-text")
    check(wrote && reopened?.textStorage.string == body, "\(name) round-trips exactly")
}

do {
    // A file the editor did not write, in a non-UTF-8 encoding.
    let url = tempDirectory.appendingPathComponent("latin.txt")
    try! "Türkçe metin".data(using: .windowsCP1254)!.write(to: url)
    let reopened = load(url, type: "public.plain-text")
    check(reopened?.textStorage.string == "Türkçe metin", "non-UTF-8 file is decoded correctly")
    check(reopened?.stringEncoding == .windowsCP1254, "original encoding is remembered for saving")
}

// MARK: - Tab key

section("Tab key")
do {
    let document = makeStyledDocument()
    let (textView, delegate) = makeTextView(for: document)
    _ = delegate

    func headIndent(atCharacter index: Int) -> CGFloat {
        let style = document.textStorage.attribute(.paragraphStyle, at: index, effectiveRange: nil) as? NSParagraphStyle
        return style?.headIndent ?? 0
    }

    // Caret at the start of the second line: Tab should indent the paragraph.
    let secondLine = (document.textStorage.string as NSString).range(of: "Ordinary").location
    textView.setSelectedRange(NSRange(location: secondLine, length: 0))
    let before = headIndent(atCharacter: secondLine)
    textView.insertTab(nil)
    let after = headIndent(atCharacter: secondLine)
    check(after == before + Theme.indentStep,
          "Tab at line start pushes the line forward by one step")

    // Shift-Tab brings it back.
    textView.insertBacktab(nil)
    check(headIndent(atCharacter: secondLine) == before, "Shift-Tab outdents the line")

    // Mid-line Tab inserts a tab character instead of indenting.
    let lengthBefore = document.textStorage.length
    textView.setSelectedRange(NSRange(location: secondLine + 4, length: 0))
    textView.insertTab(nil)
    check(document.textStorage.length == lengthBefore + 1, "Tab mid-line inserts a tab stop")
    check((document.textStorage.string as NSString).substring(
            with: NSRange(location: secondLine + 4, length: 1)) == "\t",
          "the inserted character is a tab")

    // Undo must reverse it.
    document.undoManager?.undo()
    check(document.textStorage.length == lengthBefore, "undo reverses the tab insertion")
}

// MARK: - Undo for formatting

section("Undo covers formatting, not just typing")
do {
    let document = makeStyledDocument()
    let (textView, delegate) = makeTextView(for: document)
    _ = delegate

    let bodyIndex = (document.textStorage.string as NSString).range(of: "Ordinary").location
    func size(at index: Int) -> CGFloat {
        (document.textStorage.attribute(.font, at: index, effectiveRange: nil) as? NSFont)?.pointSize ?? 0
    }

    check(TextStyle.detect(size: size(at: bodyIndex)) == .body, "starts as Body")
    textView.setSelectedRange(NSRange(location: bodyIndex, length: 4))
    textView.apply(.heading)
    check(TextStyle.detect(size: size(at: bodyIndex)) == .heading, "Heading is applied")

    document.undoManager?.undo()
    check(TextStyle.detect(size: size(at: bodyIndex)) == .body, "undo restores Body")

    document.undoManager?.redo()
    check(TextStyle.detect(size: size(at: bodyIndex)) == .heading, "redo reapplies Heading")
}

// MARK: - Autosave configuration

section("Autosave")
do {
    check(Document.autosavesInPlace, "autosaves in place")
    check(Document.autosavesDrafts, "autosaves untitled drafts")

    let document = Document()
    check(document.saveState == .clean, "a new document starts clean")
    document.updateChangeCount(.changeDone)
    check(document.saveState == .edited, "editing marks the document as pending save")

    // An image in an untitled document silently upgrades the format to .rtfd
    // so the image cannot be lost at the next autosave.
    document.noteImageInserted()
    check(document.format == .rtfd, "inserting an image into a draft switches it to .rtfd")
    check(!document.hasUnstorableImages, "no warning needed for a draft")
}

// MARK: - The editing surface actually works

section("Editing surface (the whole page accepts the caret)")
do {
    let document = Document()
    let controller = DocumentWindowController()
    document.addWindowController(controller)

    guard let window = controller.window,
          let editor = window.contentViewController as? EditorViewController else {
        check(false, "window and editor exist"); exit(1)
    }
    window.setFrame(NSRect(x: 0, y: 0, width: 900, height: 660), display: false)
    window.contentView?.layoutSubtreeIfNeeded()

    let textView = editor.textView!
    check(textView.textStorage === document.textStorage, "text view is backed by the document's storage")
    check(textView.isEditable, "text view is editable")

    guard let scrollView = textView.enclosingScrollView else {
        check(false, "text view is inside a scroll view"); exit(1)
    }
    let visible = scrollView.contentSize
    check(visible.height > 100, "scroll view has a real size (\(Int(visible.width))×\(Int(visible.height)))")

    check(textView.frame.width > 100,
          "text view has a real width (\(Int(textView.frame.width))pt)")
    check(textView.frame.height >= visible.height,
          "text view fills the visible page height — \(Int(textView.frame.height))pt vs \(Int(visible.height))pt visible")

    // The real test: clicking in the middle of the white area must land on the
    // text view, not on the empty clip view behind it.
    let middle = NSPoint(x: scrollView.bounds.midX, y: scrollView.bounds.midY)
    let inClip = scrollView.contentView.convert(middle, from: scrollView)
    let hit = scrollView.contentView.hitTest(inClip)
    check(hit === textView, "clicking the middle of the page hits the text view (got \(type(of: hit ?? NSView())))")

    // And typing must reach the document.
    textView.insertText("Hello", replacementRange: NSRange(location: 0, length: 0))
    check(document.textStorage.string == "Hello", "typed text reaches the document")

    check(textView.acceptsFirstResponder, "text view accepts first responder")
    check(window.makeFirstResponder(textView), "text view can become first responder")

    // Insert Image reaches the document through the same path the menu item and
    // toolbar button use.
    let imageURL = tempDirectory.appendingPathComponent("inserted.png")
    try! sampleImageData().write(to: imageURL)
    textView.insertImage(at: imageURL)
    check(document.containsAttachments, "Insert Image puts an image in the document")
    check(document.format == .rtfd, "the draft switches to .rtfd so the image is kept")

    // The menu item must validate, or it stays greyed out and does nothing.
    let menuItem = NSMenuItem(title: "Insert Image…",
                              action: #selector(EditorTextView.insertImage(_:)),
                              keyEquivalent: "")
    check(textView.validateMenuItem(menuItem), "the Insert Image menu item is enabled")
    check(textView.responds(to: #selector(EditorTextView.insertImage(_:))),
          "the text view answers the Insert Image action from the responder chain")

    document.undoManager?.undo()
    check(!document.containsAttachments, "undo removes the inserted image")
}

section("Resizing an image")
do {
    let document = Document()
    let controller = DocumentWindowController()
    document.addWindowController(controller)
    let window = controller.window!
    window.setFrame(NSRect(x: 0, y: 0, width: 900, height: 800), display: false)
    window.contentView?.layoutSubtreeIfNeeded()
    let textView = (window.contentViewController as! EditorViewController).textView!

    // With no run loop there is nothing to close event-based undo groups, so
    // group explicitly — this mirrors what an event cycle does in the app.
    document.undoManager?.groupsByEvent = false

    let imageURL = tempDirectory.appendingPathComponent("resizable.png")
    try! sampleImageData().write(to: imageURL)   // 1600×900
    document.undoManager?.beginUndoGrouping()
    textView.insertImage(at: imageURL)
    document.undoManager?.endUndoGrouping()

    // Select the image, as clicking on it does.
    let attachmentIndex = (document.textStorage.string as NSString)
        .range(of: "\u{FFFC}").location
    textView.setSelectedRange(NSRange(location: attachmentIndex, length: 1))
    check(textView.selectedImageAttachments().count == 1, "the selected image is found")

    func currentSize() -> NSSize {
        textView.selectedImageAttachments().first?.0.bounds.size ?? .zero
    }
    let inserted = currentSize()
    check(inserted.width > 0 && inserted.width == Theme.maxImageWidth,
          "inserted at page width (\(Int(inserted.width))pt)")

    textView.makeImageSmaller(nil)
    let smaller = currentSize()
    check(smaller.width < inserted.width, "Smaller shrinks it (\(Int(smaller.width))pt)")
    check(abs(smaller.width / smaller.height - 1600.0 / 900.0) < 0.01, "aspect ratio is kept")

    textView.makeImageLarger(nil)
    check(abs(currentSize().width - inserted.width) < 1, "Larger returns it to the previous width")

    // Clamps: it can never be enlarged past the page or shrunk out of sight.
    for _ in 0..<20 { textView.makeImageLarger(nil) }
    check(currentSize().width <= Theme.maxImageWidth, "cannot grow past the page width")
    for _ in 0..<40 { textView.makeImageSmaller(nil) }
    check(currentSize().width >= Theme.minImageWidth, "cannot shrink out of existence")

    textView.fitImageToPage(nil)
    check(currentSize().width == Theme.maxImageWidth, "Fit to Page Width")

    textView.imageActualSize(nil)
    check(currentSize().width == Theme.maxImageWidth,
          "Actual Size on an oversized image still fits the page")

    // Undo must walk the sizes back.
    let beforeUndo = currentSize().width
    textView.makeImageSmaller(nil)
    check(currentSize().width < beforeUndo, "resized once more")
    document.undoManager?.undo()
    check(abs(currentSize().width - beforeUndo) < 1, "undo restores the previous size")

    // The size must survive a save and reopen.
    textView.makeImageSmaller(nil)
    let savedWidth = currentSize().width
    let url = tempDirectory.appendingPathComponent("resized.rtfd")
    check(save(document, to: url, type: "com.apple.rtfd"), "saves with the resized image")
    if let reopened = load(url, type: "com.apple.rtfd") {
        var width: CGFloat = 0
        reopened.textStorage.enumerateAttribute(
            .attachment,
            in: NSRange(location: 0, length: reopened.textStorage.length),
            options: []) { value, _, _ in
                if let found = value as? NSTextAttachment { width = found.bounds.width }
            }
        check(width > 0 && savedWidth > 0 && abs(width - savedWidth) < 1,
              "the chosen size survives save and reopen (\(Int(width))pt vs \(Int(savedWidth))pt)")
    } else {
        check(false, "reopens the saved document")
    }
}

section("Inserting an image does not disturb the text")
do {
    let document = Document()
    let controller = DocumentWindowController()
    document.addWindowController(controller)
    let window = controller.window!
    window.setFrame(NSRect(x: 0, y: 0, width: 900, height: 800), display: false)
    window.contentView?.layoutSubtreeIfNeeded()
    let textView = (window.contentViewController as! EditorViewController).textView!

    textView.insertText("Before. After.", replacementRange: NSRange(location: 0, length: 0))

    let imageURL = tempDirectory.appendingPathComponent("mid.png")
    try! sampleImageData().write(to: imageURL)

    // Caret between the two sentences.
    let caret = (document.textStorage.string as NSString).range(of: " After.").location
    textView.setSelectedRange(NSRange(location: caret, length: 0))
    textView.insertImage(at: imageURL)

    let text = document.textStorage.string
    check(text.contains("Before."), "text before the caret survives")
    check(text.contains("After."), "text after the caret survives")
    let attachmentIndex = (text as NSString).range(of: "\u{FFFC}").location
    check(attachmentIndex == caret, "the image lands at the caret, not at the top of the document")
    check(attachmentIndex > 0, "the image is not inserted above existing text")
}

section("A tall image does not swallow the page")
do {
    // Portrait: 900 wide, 1600 tall.
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: 900, pixelsHigh: 1600,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.systemPink.setFill()
    NSBezierPath(rect: NSRect(x: 0, y: 0, width: 900, height: 1600)).fill()
    NSGraphicsContext.restoreGraphicsState()

    let url = tempDirectory.appendingPathComponent("portrait.png")
    try! rep.representation(using: .png, properties: [:])!.write(to: url)

    let document = Document()
    let (textView, delegate) = makeTextView(for: document)
    _ = delegate
    textView.insertImage(at: url)

    let size = textView.selectedImageAttachments().first?.0.bounds.size ?? .zero
    check(size.height <= Theme.maxInitialImageHeight + 0.5,
          "portrait image is capped in height (\(Int(size.height))pt)")
    check(size.width <= Theme.maxImageWidth, "and still fits the page width")
    check(abs(size.width / size.height - 900.0 / 1600.0) < 0.01, "aspect ratio is kept")
}

section("Drag handle for resizing")
do {
    let document = Document()
    let controller = DocumentWindowController()
    document.addWindowController(controller)
    let window = controller.window!
    window.setFrame(NSRect(x: 0, y: 0, width: 900, height: 800), display: false)
    window.contentView?.layoutSubtreeIfNeeded()
    let textView = (window.contentViewController as! EditorViewController).textView!

    let imageURL = tempDirectory.appendingPathComponent("handle.png")
    try! sampleImageData().write(to: imageURL)
    textView.insertImage(at: imageURL)
    textView.layoutManager?.ensureLayout(for: textView.textContainer!)

    let index = (document.textStorage.string as NSString).range(of: "\u{FFFC}").location
    textView.setSelectedRange(NSRange(location: index, length: 1))

    check(textView.singleSelectedImage() != nil, "exactly one image is selected")

    guard let imageRect = textView.imageRect(at: NSRange(location: index, length: 1)),
          let handle = textView.resizeHandleRect(at: NSRange(location: index, length: 1)) else {
        check(false, "the image has a drawn rect and a handle"); exit(1)
    }
    check(imageRect.width > 100 && imageRect.height > 50,
          "image rect is real (\(Int(imageRect.width))×\(Int(imageRect.height)))")

    // The outline must hug the image itself. Measuring the line fragment
    // instead would make it taller than the picture.
    let drawn = textView.selectedImageAttachments().first!.0.bounds.size
    check(abs(imageRect.width - drawn.width) < 1 && abs(imageRect.height - drawn.height) < 1,
          "outline matches the image, not the line fragment "
          + "(\(Int(imageRect.height))pt vs image \(Int(drawn.height))pt)")
    check(abs(handle.midX - imageRect.maxX) < 1, "handle sits on the right edge")
    check(abs(handle.midY - imageRect.maxY) < 1, "handle sits on the bottom edge")
    check(handle.width >= 10, "handle is big enough to grab (\(Int(handle.width))pt)")
}

print("\n\(checks - failures)/\(checks) checks passed")
exit(failures == 0 ? 0 : 1)
