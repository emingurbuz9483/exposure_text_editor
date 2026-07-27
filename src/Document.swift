import AppKit

/// How a document is stored on disk.
///
/// The editor keeps exactly two rich formats (RTF and RTFD) and treats
/// *everything else* as plain text. That rule is what lets you open and edit
/// any file type — `.txt`, `.md`, `.py`, `.json`, `.csv`, `.log`, a file with no
/// extension at all — without the editor guessing at a structure it does not
/// have.
enum DocumentFormat {
    case rtf   // rich text
    case rtfd  // rich text with embedded images (a package)
    case plain // any other extension: edited as text, saved as text

    var typeName: String {
        switch self {
        case .rtf: return "public.rtf"
        case .rtfd: return "com.apple.rtfd"
        case .plain: return "public.plain-text"
        }
    }

    var defaultExtension: String {
        switch self {
        case .rtf: return "rtf"
        case .rtfd: return "rtfd"
        case .plain: return "txt"
        }
    }

    var supportsFormatting: Bool { self != .plain }
    var supportsImages: Bool { self == .rtfd }

    var displayName: String {
        switch self {
        case .rtf: return "Rich Text"
        case .rtfd: return "Rich Text with Images"
        case .plain: return "Plain Text"
        }
    }

    static func forTypeName(_ typeName: String) -> DocumentFormat {
        switch typeName {
        case "public.rtf": return .rtf
        case "com.apple.rtfd", "public.rtfd": return .rtfd
        default: return .plain
        }
    }

    static func forExtension(_ ext: String) -> DocumentFormat {
        switch ext.lowercased() {
        case "rtf": return .rtf
        case "rtfd": return .rtfd
        default: return .plain
        }
    }
}

/// Where the document currently is in its save cycle, for the status bar.
enum SaveState: Equatable {
    case clean
    case edited
    case saving
    case savedJustNow
}

/// Exposed to the Objective-C runtime under a fixed name so `NSDocumentClass`
/// in Info.plist does not depend on Swift module name mangling.
@objc(ExposureDocument)
final class Document: NSDocument {

    /// The single source of truth for the document's content. The editor's
    /// layout manager attaches to this, so text and undo state live with the
    /// document rather than with the window.
    let textStorage = NSTextStorage()

    private(set) var format: DocumentFormat = .rtf

    /// Text encoding a plain-text file was read with, so we write it back the
    /// same way instead of silently converting someone's file to UTF-8.
    private(set) var stringEncoding: String.Encoding = .utf8

    /// Set when the author put an image into a document whose format cannot
    /// store it, so the status bar can say so instead of losing it quietly.
    private(set) var hasUnstorableImages = false

    private(set) var saveState: SaveState = .clean

    /// Called on the main thread whenever something the UI displays changes.
    var onStateChange: (() -> Void)?

    // MARK: - Lifecycle

    override init() {
        super.init()
        fileType = DocumentFormat.rtf.typeName
        textStorage.setAttributes(TextStyle.defaultTypingAttributes,
                                  range: NSRange(location: 0, length: 0))
    }

    override class var autosavesInPlace: Bool { true }
    override class var autosavesDrafts: Bool { true }

    override class var readableTypes: [String] {
        ["public.rtf", "com.apple.rtfd", "public.plain-text", "public.text",
         "public.source-code", "net.daringfireball.markdown", "public.data"]
    }

    override class var writableTypes: [String] {
        // More than one writable type makes AppKit put a File Format popup in
        // the Save panel for free.
        ["public.rtf", "com.apple.rtfd", "public.plain-text"]
    }

    override class func isNativeType(_ type: String) -> Bool { true }

    override func fileNameExtension(forType typeName: String,
                                    saveOperation: NSDocument.SaveOperationType) -> String? {
        DocumentFormat.forTypeName(typeName).defaultExtension
    }

    override func makeWindowControllers() {
        addWindowController(DocumentWindowController())
    }

    // MARK: - Reading

    override func read(from url: URL, ofType typeName: String) throws {
        // The extension on disk is the most reliable signal — a `.rtf` opened
        // via "Open With" can arrive with a generic type name.
        let byExtension = DocumentFormat.forExtension(url.pathExtension)
        let resolved = byExtension == .plain ? DocumentFormat.forTypeName(typeName) : byExtension

        switch resolved {
        case .rtf, .rtfd:
            try readRichText(from: url, format: resolved)
        case .plain:
            try readPlainText(from: url)
        }

        normalizeAttachments()
        hasUnstorableImages = false
        saveState = .clean
        notifyStateChanged()
    }

    // MARK: - Image sizes on disk
    //
    // RTFD records how large an image is drawn (`\width`/`\height` in the
    // embedded RTF), but AppKit's reader discards those values and hands the
    // attachment back at its full pixel size. So the chosen sizes are kept in a
    // small property list inside the `.rtfd` package, in document order.
    // Other apps simply ignore the extra file and show the image at the size
    // RTFD recorded.

    private static let attachmentSizesFilename = "ExposureImageSizes.plist"

    private func forEachAttachment(_ body: (NSTextAttachment) -> Void) {
        guard textStorage.length > 0 else { return }
        textStorage.enumerateAttribute(.attachment,
                                       in: NSRange(location: 0, length: textStorage.length),
                                       options: []) { value, _, _ in
            if let attachment = value as? NSTextAttachment { body(attachment) }
        }
    }

    private func writeAttachmentSizes(into packageURL: URL) throws {
        var sizes: [[Double]] = []
        forEachAttachment { attachment in
            let size = Document.displaySize(of: attachment) ?? .zero
            sizes.append([Double(size.width), Double(size.height)])
        }
        guard !sizes.isEmpty else { return }
        let data = try PropertyListSerialization.data(fromPropertyList: sizes, format: .binary, options: 0)
        try data.write(to: packageURL.appendingPathComponent(Document.attachmentSizesFilename),
                       options: .atomic)
    }

    private func applyAttachmentSizes(from packageURL: URL) {
        let url = packageURL.appendingPathComponent(Document.attachmentSizesFilename)
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let sizes = plist as? [[Double]] else { return }

        var index = 0
        forEachAttachment { attachment in
            defer { index += 1 }
            guard index < sizes.count, sizes[index].count == 2 else { return }
            let size = NSSize(width: sizes[index][0], height: sizes[index][1])
            guard size.width > 0, size.height > 0 else { return }
            Document.setDisplaySize(size, on: attachment)
        }
    }

    private func readRichText(from url: URL, format: DocumentFormat) throws {
        let type: NSAttributedString.DocumentType = (format == .rtfd) ? .rtfd : .rtf
        var attributes: NSDictionary?
        let string = try NSAttributedString(
            url: url,
            options: [.documentType: type],
            documentAttributes: &attributes)

        textStorage.setAttributedString(string)
        self.format = format
        self.stringEncoding = .utf8

        if format == .rtfd {
            applyAttachmentSizes(from: url)
        }
    }

    private func readPlainText(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let (text, encoding) = Document.decode(data)
        self.stringEncoding = encoding
        self.format = .plain

        // Source files get a monospaced face; prose gets the body style.
        let isCode = Document.codeExtensions.contains(url.pathExtension.lowercased())
        let paragraph = NSMutableParagraphStyle()
        paragraph.setParagraphStyle(TextStyle.baseParagraphStyle)
        if isCode {
            paragraph.lineHeightMultiple = 1.15
            paragraph.paragraphSpacing = 0
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: isCode ? Theme.codeFont(size: 13) : TextStyle.body.font,
            .foregroundColor: Theme.documentTextColor,
            .paragraphStyle: paragraph,
        ]
        textStorage.setAttributedString(NSAttributedString(string: text, attributes: attributes))
    }

    /// Best-effort text decoding. Tries the encodings a Turkish or Western
    /// European text file is realistically saved in before giving up.
    private static func decode(_ data: Data) -> (String, String.Encoding) {
        if let utf8 = String(data: data, encoding: .utf8) {
            return (utf8, .utf8)
        }
        for encoding in [String.Encoding.windowsCP1254, .isoLatin1, .windowsCP1252, .macOSRoman] {
            if let text = String(data: data, encoding: encoding) {
                return (text, encoding)
            }
        }
        // Last resort: never fail to open a file the author asked for.
        return (String(decoding: data, as: UTF8.self), .utf8)
    }

    private static let codeExtensions: Set<String> = [
        "swift", "py", "js", "ts", "jsx", "tsx", "json", "c", "h", "cpp", "hpp",
        "m", "mm", "java", "kt", "go", "rs", "rb", "php", "sh", "zsh", "bash",
        "yml", "yaml", "toml", "ini", "conf", "cfg", "sql", "css", "scss",
        "html", "htm", "xml", "svg", "log", "csv", "tsv", "env", "gradle", "pl",
        "lua", "r", "dart", "vue", "makefile", "cmake", "gitignore",
    ]

    // MARK: - Writing

    override func write(to url: URL,
                        ofType typeName: String,
                        for saveOperation: NSDocument.SaveOperationType,
                        originalContentsURL: URL?) throws {
        let target = DocumentFormat.forTypeName(typeName)
        let full = NSRange(location: 0, length: textStorage.length)

        switch target {
        case .rtfd:
            let wrapper = try textStorage.fileWrapper(
                from: full,
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtfd])
            try wrapper.write(to: url, options: .atomic, originalContentsURL: originalContentsURL)
            try writeAttachmentSizes(into: url)

        case .rtf:
            let data = try textStorage.data(
                from: full,
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
            try data.write(to: url, options: .atomic)

        case .plain:
            let text = textStorage.string
            let data = text.data(using: stringEncoding)
                ?? Data(text.utf8)  // encoding can't represent new characters
            try data.write(to: url, options: .atomic)
        }

        // Saving is also how the document's format changes (Save As with a
        // different File Format), so keep our copy in step.
        if saveOperation != .autosaveElsewhereOperation {
            format = target
            if target.supportsImages || !containsAttachments {
                hasUnstorableImages = false
            }
        }
    }

    /// The text storage is main-thread state; keep writing synchronous.
    override func canAsynchronouslyWrite(to url: URL,
                                         ofType typeName: String,
                                         for saveOperation: NSDocument.SaveOperationType) -> Bool {
        false
    }

    override func prepareSavePanel(_ savePanel: NSSavePanel) -> Bool {
        // Let the author type any extension they like — `notes.md`, `run.py` —
        // instead of having one forced on them.
        savePanel.allowsOtherFileTypes = true
        savePanel.isExtensionHidden = false
        savePanel.canCreateDirectories = true
        return true
    }

    // MARK: - Save status

    override func autosave(withImplicitCancellability implicit: Bool,
                           completionHandler: @escaping ((any Error)?) -> Void) {
        guard isDocumentEdited || hasUnautosavedChanges else {
            completionHandler(nil)
            return
        }
        setSaveState(.saving)
        super.autosave(withImplicitCancellability: implicit) { [weak self] error in
            self?.finishSave(error: error)
            completionHandler(error)
        }
    }

    override func save(to url: URL,
                       ofType typeName: String,
                       for saveOperation: NSDocument.SaveOperationType,
                       completionHandler: @escaping ((any Error)?) -> Void) {
        setSaveState(.saving)
        super.save(to: url, ofType: typeName, for: saveOperation) { [weak self] error in
            self?.finishSave(error: error)
            completionHandler(error)
        }
    }

    private func finishSave(error: (any Error)?) {
        guard error == nil else {
            setSaveState(.edited)
            return
        }
        setSaveState(.savedJustNow)
        // Fade "Saved" back to the quiet state after a moment.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            guard let self, self.saveState == .savedJustNow else { return }
            self.setSaveState(self.isDocumentEdited ? .edited : .clean)
        }
    }

    private func setSaveState(_ state: SaveState) {
        saveState = state
        notifyStateChanged()
    }

    override func updateChangeCount(_ change: NSDocument.ChangeType) {
        super.updateChangeCount(change)
        if saveState != .saving {
            saveState = isDocumentEdited ? .edited : .clean
        }
        notifyStateChanged()
    }

    // MARK: - Images

    var containsAttachments: Bool {
        guard textStorage.length > 0 else { return false }
        var found = false
        textStorage.enumerateAttribute(.attachment,
                                       in: NSRange(location: 0, length: textStorage.length),
                                       options: []) { value, _, stop in
            if value != nil {
                found = true
                stop.pointee = true
            }
        }
        return found
    }

    /// Called after an image lands in the document. An untitled document simply
    /// becomes an RTFD document; a document already saved as `.rtf` or plain
    /// text cannot hold the image, and the author is told rather than losing it
    /// at the next autosave.
    func noteImageInserted() {
        if fileURL == nil {
            format = .rtfd
            fileType = DocumentFormat.rtfd.typeName
            hasUnstorableImages = false
        } else if !format.supportsImages {
            hasUnstorableImages = true
        }
        notifyStateChanged()
    }

    /// Constrains attachments to the width of the writing column. Images pasted
    /// or dropped in arrive at their full pixel size, which on a modern camera
    /// image is far wider than the page.
    func normalizeAttachments() {
        guard textStorage.length > 0 else { return }
        let maxWidth = Theme.maxImageWidth
        textStorage.enumerateAttribute(.attachment,
                                       in: NSRange(location: 0, length: textStorage.length),
                                       options: []) { value, _, _ in
            guard let attachment = value as? NSTextAttachment else { return }
            // Respect a size the author chose; only step in when the image has
            // no size yet or is wider than the page.
            guard let size = Document.displaySize(of: attachment), size.width > 0, size.height > 0 else { return }
            if size.width > maxWidth || size.height > Theme.maxInitialImageHeight {
                let scale = min(maxWidth / size.width, Theme.maxInitialImageHeight / size.height)
                Document.setDisplaySize(NSSize(width: size.width * scale, height: size.height * scale),
                                        on: attachment)
            } else if attachment.bounds.size == .zero {
                Document.setDisplaySize(size, on: attachment)
            }
        }
    }

    /// How large the image is currently drawn.
    static func displaySize(of attachment: NSTextAttachment) -> NSSize? {
        if attachment.bounds.size.width > 0 { return attachment.bounds.size }
        if let image = attachment.image, image.size.width > 0 { return image.size }
        if let contents = attachment.fileWrapper?.regularFileContents,
           let image = NSImage(data: contents) {
            return image.size
        }
        if let cell = attachment.attachmentCell {
            let size = cell.cellSize()
            return size == .zero ? nil : size
        }
        return nil
    }

    /// Sets the drawn size. Both halves matter: `bounds` is what the layout
    /// manager draws, while the RTFD writer takes the size it records in the
    /// file from the image itself — set only one and the size is lost on
    /// reopen.
    static func setDisplaySize(_ size: NSSize, on attachment: NSTextAttachment) {
        attachment.bounds = NSRect(origin: .zero, size: size)
        attachment.image?.size = size
        if let cell = attachment.attachmentCell as? NSTextAttachmentCell {
            cell.image?.size = size
        }
    }

    /// The image's true size in pixels, independent of how large it is drawn.
    /// This is the reference for "Actual Size" and for keeping the aspect ratio
    /// while resizing, so it must not be affected by earlier resizes.
    static func intrinsicSize(of attachment: NSTextAttachment) -> NSSize? {
        // Bitmap representations carry the real pixel dimensions even after the
        // NSImage's display size has been changed.
        let representations = attachment.image?.representations
            ?? (attachment.attachmentCell as? NSTextAttachmentCell)?.image?.representations
        if let representation = representations?.first,
           representation.pixelsWide > 0, representation.pixelsHigh > 0 {
            return NSSize(width: representation.pixelsWide, height: representation.pixelsHigh)
        }
        if let contents = attachment.fileWrapper?.regularFileContents,
           let image = NSImage(data: contents),
           let representation = image.representations.first,
           representation.pixelsWide > 0 {
            return NSSize(width: representation.pixelsWide, height: representation.pixelsHigh)
        }
        return displaySize(of: attachment)
    }

    // MARK: - Helpers

    private func notifyStateChanged() {
        if Thread.isMainThread {
            onStateChange?()
        } else {
            DispatchQueue.main.async { [weak self] in self?.onStateChange?() }
        }
    }
}
