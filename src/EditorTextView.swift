import AppKit
import UniformTypeIdentifiers

/// The writing surface.
///
/// Everything here routes through `shouldChangeText` / `didChangeText` so that
/// each edit — including attribute-only edits like applying Heading or changing
/// indentation — is registered with the document's undo manager and counts as a
/// change for autosave.
final class EditorTextView: NSTextView {

    weak var document: Document?

    /// Raised when an image is inserted, so the document can decide whether its
    /// on-disk format can actually hold it.
    var onImageInserted: (() -> Void)?

    /// A short document would otherwise leave the text view smaller than the
    /// visible page, and a click on the white space below the last line would
    /// land on the clip view instead of placing the caret. Enforcing the floor
    /// here means no ordering of layout callbacks can defeat it.
    override func setFrameSize(_ newSize: NSSize) {
        var size = newSize
        if let clipView = superview as? NSClipView {
            size.height = max(size.height, clipView.bounds.height)
        }
        super.setFrameSize(size)
    }

    // MARK: - Tab key
    //
    // Tab pushes the line forward. With a selection spanning lines, or with the
    // caret at the start of a line, it indents whole paragraphs; in the middle
    // of a line it inserts a tab stop. Shift-Tab always outdents. In a plain
    // text or source file it inserts a real tab character instead, because
    // paragraph indentation cannot be written to a `.py` or `.txt` file.

    override func insertTab(_ sender: Any?) {
        guard document?.format.supportsFormatting ?? true else {
            super.insertTab(sender)
            return
        }

        if shouldIndentParagraphs() {
            changeIndent(by: +1)
        } else {
            super.insertTab(sender)
        }
    }

    override func insertBacktab(_ sender: Any?) {
        guard document?.format.supportsFormatting ?? true else {
            outdentPlainText()
            return
        }
        changeIndent(by: -1)
    }

    private func shouldIndentParagraphs() -> Bool {
        let selection = selectedRange()
        let text = string as NSString
        if selection.length > 0 {
            // A selection that covers more than one paragraph indents them all.
            let paragraph = text.paragraphRange(for: selection)
            return paragraph.length > selection.length
                || text.substring(with: selection).contains("\n")
                || selection.location == paragraph.location
        }
        // Caret at the very start of a line.
        return selection.location == text.paragraphRange(for: selection).location
    }

    @objc func increaseIndent(_ sender: Any?) { changeIndent(by: +1) }
    @objc func decreaseIndent(_ sender: Any?) { changeIndent(by: -1) }

    private func changeIndent(by steps: Int) {
        let paragraphs = selectedParagraphRanges()
        guard !paragraphs.isEmpty, let storage = textStorage else { return }

        // An empty document has no attributes to read; only typing attributes
        // can carry the indent forward.
        if storage.length == 0 {
            let style = NSMutableParagraphStyle()
            style.setParagraphStyle(
                (typingAttributes[.paragraphStyle] as? NSParagraphStyle) ?? TextStyle.baseParagraphStyle)
            let indent = max(0, style.headIndent + CGFloat(steps) * Theme.indentStep)
            style.headIndent = indent
            style.firstLineHeadIndent = indent
            typingAttributes[.paragraphStyle] = style
            return
        }

        mutateAttributes(in: paragraphs) { storage in
            for range in paragraphs where range.location < storage.length {
                let existing = storage.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle
                let style = NSMutableParagraphStyle()
                style.setParagraphStyle(existing ?? TextStyle.baseParagraphStyle)
                let indent = max(0, style.headIndent + CGFloat(steps) * Theme.indentStep)
                style.headIndent = indent
                style.firstLineHeadIndent = indent
                storage.addAttribute(.paragraphStyle, value: style, range: range)
            }
        }

        // Keep typing attributes in step so the next character typed on an
        // empty indented line stays indented.
        if selectedRange().length == 0,
           let first = paragraphs.first,
           first.location < storage.length,
           let style = storage.attribute(.paragraphStyle, at: first.location, effectiveRange: nil) {
            typingAttributes[.paragraphStyle] = style
        }
    }

    /// Shift-Tab in a plain text file: strip one leading tab, or up to four
    /// leading spaces, from each selected line.
    private func outdentPlainText() {
        guard let storage = textStorage else { return }
        let text = string as NSString
        let paragraphs = selectedParagraphRanges()

        var edits: [(NSRange, String)] = []
        for range in paragraphs {
            let line = text.substring(with: range)
            if line.hasPrefix("\t") {
                edits.append((NSRange(location: range.location, length: 1), ""))
            } else {
                let spaces = line.prefix(while: { $0 == " " }).count
                if spaces > 0 {
                    edits.append((NSRange(location: range.location, length: min(4, spaces)), ""))
                }
            }
        }
        guard !edits.isEmpty else { return }

        let ranges = edits.map { NSValue(range: $0.0) }
        let strings = edits.map { $0.1 }
        guard shouldChangeText(inRanges: ranges, replacementStrings: strings) else { return }
        storage.beginEditing()
        // Apply back to front so earlier edits do not shift later ranges.
        for (range, replacement) in edits.reversed() {
            storage.replaceCharacters(in: range, with: replacement)
        }
        storage.endEditing()
        didChangeText()
    }

    // MARK: - Paragraph styles

    @objc func applyTextStyle(_ sender: Any?) {
        let tag: Int
        switch sender {
        case let item as NSMenuItem: tag = item.tag
        case let control as NSControl: tag = control.tag
        default: return
        }
        guard let style = TextStyle(rawValue: tag) else { return }
        apply(style)
    }

    func apply(_ style: TextStyle) {
        let paragraphs = selectedParagraphRanges()
        guard !paragraphs.isEmpty else { return }

        mutateAttributes(in: paragraphs) { storage in
            for range in paragraphs {
                style.apply(to: storage, range: range)
            }
        }
        typingAttributes = style.typingAttributes(basedOn: typingAttributes)
    }

    /// The full paragraph range(s) touched by the current selection. Always
    /// returns at least one range so styling an empty document works.
    private func selectedParagraphRanges() -> [NSRange] {
        let text = string as NSString
        var result: [NSRange] = []
        for value in selectedRanges {
            let selection = value.rangeValue
            if text.length == 0 {
                result.append(NSRange(location: 0, length: 0))
                continue
            }
            let clamped = NSRange(location: min(selection.location, text.length),
                                  length: min(selection.length, text.length - min(selection.location, text.length)))
            var location = clamped.location
            let end = max(NSMaxRange(clamped), clamped.location)
            repeat {
                let paragraph = text.paragraphRange(for: NSRange(location: location, length: 0))
                result.append(paragraph)
                location = NSMaxRange(paragraph)
            } while location < end
        }
        return result
    }

    /// Wraps an attribute-only mutation in the undo registration NSTextView
    /// expects. Without `shouldChangeText`, formatting changes would not be
    /// undoable and would not mark the document dirty.
    private func mutateAttributes(in ranges: [NSRange], _ body: (NSTextStorage) -> Void) {
        guard let storage = textStorage else { return }
        let values = ranges.map { NSValue(range: $0) }
        guard shouldChangeText(inRanges: values, replacementStrings: nil) else { return }
        storage.beginEditing()
        body(storage)
        storage.endEditing()
        didChangeText()
    }

    // MARK: - Images

    @objc func insertImage(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.title = "Insert Image"
        panel.prompt = "Insert"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.image]

        // Remember where the caret was. Presenting the sheet takes first
        // responder away, which collapses the selection to the start of the
        // document — without this the image lands above everything already
        // written instead of at the insertion point.
        let insertionPoint = selectedRange()

        panel.beginSheetModal(for: window ?? NSApp.keyWindow ?? NSWindow()) { [weak self] response in
            guard response == .OK, let url = panel.url, let self else { return }
            self.window?.makeFirstResponder(self)
            let length = self.textStorage?.length ?? 0
            let restored = NSRange(location: min(insertionPoint.location, length),
                                   length: min(insertionPoint.length, length - min(insertionPoint.location, length)))
            self.setSelectedRange(restored)
            self.insertImage(at: url)
        }
    }

    func insertImage(at url: URL) {
        guard let data = try? Data(contentsOf: url), let image = NSImage(data: data) else {
            NSSound.beep()
            return
        }

        let attachment = NSTextAttachment()
        // The file wrapper is what actually gets serialised into an RTFD
        // package; the image and explicit bounds control how it is drawn.
        let wrapper = FileWrapper(regularFileWithContents: data)
        wrapper.preferredFilename = url.lastPathComponent
        attachment.fileWrapper = wrapper
        attachment.image = image
        Document.setDisplaySize(scaledSize(for: image.size), on: attachment)

        let attributed = NSMutableAttributedString(attachment: attachment)
        // The surrounding paragraph style, but without the line-height multiple:
        // applied to a 364pt-tall image that multiplier adds a hundred points of
        // dead space above the picture.
        let paragraph = NSMutableParagraphStyle()
        paragraph.setParagraphStyle(
            (typingAttributes[.paragraphStyle] as? NSParagraphStyle) ?? TextStyle.baseParagraphStyle)
        paragraph.lineHeightMultiple = 1
        paragraph.paragraphSpacing = 8
        paragraph.paragraphSpacingBefore = 8
        attributed.addAttributes([.paragraphStyle: paragraph],
                                 range: NSRange(location: 0, length: attributed.length))

        insertText(attributed, replacementRange: selectedRange())
        scrollRangeToVisible(selectedRange())
        onImageInserted?()
    }

    /// The size an image is placed at: no wider than the page and no taller
    /// than a comfortable block, so a portrait photo does not fill the window
    /// and hide the text around it.
    private func scaledSize(for size: NSSize) -> NSSize {
        guard size.width > 0, size.height > 0 else { return size }
        var scale = min(1, Theme.maxImageWidth / size.width)
        scale = min(scale, Theme.maxInitialImageHeight / size.height)
        guard scale < 1 else { return size }
        return NSSize(width: size.width * scale, height: size.height * scale)
    }

    // MARK: - Image size
    //
    // Click an image to select it, then resize it from Format ▸ Image or with
    // ⌘+ / ⌘-. The aspect ratio is always kept, and every change is undoable.

    @objc func makeImageLarger(_ sender: Any?) { scaleSelectedImages(by: 1.15) }

    @objc func makeImageSmaller(_ sender: Any?) { scaleSelectedImages(by: 1 / 1.15) }

    @objc func fitImageToPage(_ sender: Any?) {
        resizeSelectedImages { _, _ in Theme.maxImageWidth }
    }

    @objc func imageActualSize(_ sender: Any?) {
        resizeSelectedImages { natural, _ in natural.width }
    }

    private func scaleSelectedImages(by factor: CGFloat) {
        resizeSelectedImages { _, current in current.width * factor }
    }

    /// Applies a new width to every selected image, keeping its aspect ratio.
    /// The closure receives the image's natural size and its current drawn size.
    private func resizeSelectedImages(_ width: (NSSize, NSSize) -> CGFloat) {
        let selected = selectedImageAttachments()
        guard !selected.isEmpty else {
            NSSound.beep()
            return
        }
        // One explicit group per invocation, so each ⌘- is exactly one undo
        // step rather than relying on the run loop to close the group for us.
        undoManager?.beginUndoGrouping()
        undoManager?.setActionName("Resize Image")
        defer { undoManager?.endUndoGrouping() }

        for (attachment, range) in selected {
            guard let natural = Document.intrinsicSize(of: attachment), natural.width > 0 else { continue }
            let current = Document.displaySize(of: attachment) ?? natural
            let target = min(max(width(natural, current), Theme.minImageWidth), Theme.maxImageWidth)
            // Not rounded: rounding here makes Larger/Smaller drift apart, so a
            // shrink followed by a grow would not return to the original size.
            let size = NSSize(width: target, height: natural.height * target / natural.width)
            apply(size, to: attachment, at: range)
        }
    }

    /// Changing an attachment's bounds mutates the attachment object rather
    /// than the text, so undo has to be registered by hand — the attribute
    /// itself never changes identity.
    private func apply(_ size: NSSize, to attachment: NSTextAttachment, at range: NSRange) {
        let previous = Document.displaySize(of: attachment) ?? size
        undoManager?.registerUndo(withTarget: self) { view in
            view.apply(previous, to: attachment, at: range)
        }
        Document.setDisplaySize(size, on: attachment)
        layoutManager?.invalidateLayout(forCharacterRange: range, actualCharacterRange: nil)
        layoutManager?.invalidateDisplay(forCharacterRange: range)
        didChangeText()
    }

    // MARK: - Dragging an image to resize it
    //
    // Click an image to select it: it gets an outline and a handle in its
    // bottom-right corner. Dragging that handle resizes the image live, and the
    // whole drag collapses into a single undo step.

    private static let handleDiameter: CGFloat = 12

    /// The one image the selection is on, if it is exactly one.
    func singleSelectedImage() -> (NSTextAttachment, NSRange)? {
        let images = selectedImageAttachments()
        return images.count == 1 ? images[0] : nil
    }

    /// Where the image at `range` is actually drawn, in this view's
    /// coordinates.
    ///
    /// Deliberately not `boundingRect(forGlyphRange:)` — that returns the whole
    /// line fragment, which is taller than the image once paragraph spacing is
    /// involved, and would put the outline and handle away from the image's
    /// edges. This measures from the baseline instead.
    func imageRect(at range: NSRange) -> NSRect? {
        guard let layoutManager, let storage = textStorage,
              range.location < storage.length,
              let attachment = storage.attribute(.attachment, at: range.location,
                                                 effectiveRange: nil) as? NSTextAttachment,
              let size = Document.displaySize(of: attachment),
              size.width > 0, size.height > 0
        else { return nil }

        let glyphRange = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        guard glyphRange.length > 0 else { return nil }

        let lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphRange.location, effectiveRange: nil)
        let baseline = layoutManager.location(forGlyphAt: glyphRange.location)
        let origin = textContainerOrigin

        // The view is flipped, so the image hangs above its baseline.
        return NSRect(x: lineRect.minX + baseline.x + origin.x + attachment.bounds.origin.x,
                      y: lineRect.minY + baseline.y + origin.y - size.height - attachment.bounds.origin.y,
                      width: size.width,
                      height: size.height)
    }

    func resizeHandleRect(at range: NSRange) -> NSRect? {
        guard let rect = imageRect(at: range) else { return nil }
        let d = EditorTextView.handleDiameter
        // The view is flipped, so maxY is the bottom edge of the image.
        return NSRect(x: rect.maxX - d / 2, y: rect.maxY - d / 2, width: d, height: d)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let (_, range) = singleSelectedImage(),
              let rect = imageRect(at: range),
              let handle = resizeHandleRect(at: range) else { return }

        NSColor.controlAccentColor.setStroke()
        let outline = NSBezierPath(rect: rect.insetBy(dx: -1.5, dy: -1.5))
        outline.lineWidth = 2
        outline.stroke()

        NSColor.controlAccentColor.setFill()
        NSBezierPath(ovalIn: handle).fill()
        NSColor.white.setStroke()
        let ring = NSBezierPath(ovalIn: handle.insetBy(dx: 1, dy: 1))
        ring.lineWidth = 1.5
        ring.stroke()
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if let (attachment, range) = singleSelectedImage(),
           let handle = resizeHandleRect(at: range),
           handle.insetBy(dx: -5, dy: -5).contains(point) {
            trackResize(of: attachment, at: range, from: event)
            return
        }
        super.mouseDown(with: event)
    }

    private func trackResize(of attachment: NSTextAttachment, at range: NSRange, from startEvent: NSEvent) {
        guard let natural = Document.intrinsicSize(of: attachment), natural.width > 0 else { return }
        let startWidth = (Document.displaySize(of: attachment) ?? natural).width
        let startX = convert(startEvent.locationInWindow, from: nil).x

        func size(forWidth width: CGFloat) -> NSSize {
            let clamped = min(max(width, Theme.minImageWidth), Theme.maxImageWidth)
            return NSSize(width: clamped, height: natural.height * clamped / natural.width)
        }

        var finalSize = size(forWidth: startWidth)
        while let event = window?.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            if event.type == .leftMouseUp { break }
            let x = convert(event.locationInWindow, from: nil).x
            finalSize = size(forWidth: startWidth + (x - startX))
            Document.setDisplaySize(finalSize, on: attachment)
            refreshLayout(for: range)
        }

        // Put the original size back, then reapply through the undoable path so
        // the drag is one step rather than hundreds of mouse-moved steps.
        Document.setDisplaySize(size(forWidth: startWidth), on: attachment)
        undoManager?.beginUndoGrouping()
        undoManager?.setActionName("Resize Image")
        apply(finalSize, to: attachment, at: range)
        undoManager?.endUndoGrouping()
    }

    private func refreshLayout(for range: NSRange) {
        layoutManager?.invalidateLayout(forCharacterRange: range, actualCharacterRange: nil)
        layoutManager?.invalidateDisplay(forCharacterRange: range)
        needsDisplay = true
    }

    override func setSelectedRanges(_ ranges: [NSValue],
                                    affinity: NSSelectionAffinity,
                                    stillSelecting: Bool) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting)
        // Redraw so the outline and handle follow the selection.
        needsDisplay = true
        window?.invalidateCursorRects(for: self)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // ⌘= as an alias for ⌘+: on most keyboard layouts "+" needs Shift, and
        // the unshifted key is what people actually reach for.
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers == "=",
           !selectedImageAttachments().isEmpty {
            makeImageLarger(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        if let (_, range) = singleSelectedImage(), let handle = resizeHandleRect(at: range) {
            addCursorRect(handle.insetBy(dx: -5, dy: -5), cursor: .resizeLeftRight)
        }
    }

    /// Images covered by the selection, or the one immediately beside the caret
    /// so a single click on an image is enough to resize it.
    func selectedImageAttachments() -> [(NSTextAttachment, NSRange)] {
        guard let storage = textStorage, storage.length > 0 else { return [] }

        var searchRanges = selectedRanges.map { $0.rangeValue }.filter { $0.length > 0 }
        if searchRanges.isEmpty {
            let caret = selectedRange().location
            if caret > 0 { searchRanges.append(NSRange(location: caret - 1, length: 1)) }
            if caret < storage.length { searchRanges.append(NSRange(location: caret, length: 1)) }
        }

        var found: [(NSTextAttachment, NSRange)] = []
        for range in searchRanges {
            let clamped = NSIntersectionRange(range, NSRange(location: 0, length: storage.length))
            guard clamped.length > 0 else { continue }
            storage.enumerateAttribute(.attachment, in: clamped, options: []) { value, subrange, _ in
                guard let attachment = value as? NSTextAttachment else { return }
                guard !found.contains(where: { NSEqualRanges($0.1, subrange) }) else { return }
                found.append((attachment, subrange))
            }
        }
        return found
    }

    // Pasted and dragged images arrive at full size and bypass `insertImage`,
    // so normalise them once the text view has taken them in.

    override func paste(_ sender: Any?) {
        super.paste(sender)
        handlePossibleImageImport()
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let accepted = super.performDragOperation(sender)
        if accepted { handlePossibleImageImport() }
        return accepted
    }

    private func handlePossibleImageImport() {
        guard let document, document.containsAttachments else { return }
        document.normalizeAttachments()
        // Re-lay out so the new attachment bounds take effect immediately.
        if let layoutManager, let storage = textStorage {
            let full = NSRange(location: 0, length: storage.length)
            layoutManager.invalidateLayout(forCharacterRange: full, actualCharacterRange: nil)
            layoutManager.invalidateDisplay(forCharacterRange: full)
        }
        onImageInserted?()
    }

    // MARK: - Validation

    override func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(applyTextStyle(_:)):
            guard document?.format.supportsFormatting ?? true else {
                item.state = .off
                return false
            }
            item.state = (currentTextStyle().rawValue == item.tag) ? .on : .off
            return true

        case #selector(insertImage(_:)):
            return isRichText

        case #selector(makeImageLarger(_:)), #selector(makeImageSmaller(_:)),
             #selector(fitImageToPage(_:)), #selector(imageActualSize(_:)):
            // Only meaningful with an image selected, so the menu greys out
            // rather than beeping at you.
            return !selectedImageAttachments().isEmpty

        case #selector(increaseIndent(_:)), #selector(decreaseIndent(_:)):
            return document?.format.supportsFormatting ?? true

        default:
            return super.validateMenuItem(item)
        }
    }

    /// The style the caret is currently sitting in.
    func currentTextStyle() -> TextStyle {
        let selection = selectedRange()
        guard let storage = textStorage, storage.length > 0 else {
            return TextStyle.detect(in: typingAttributes)
        }
        let index = min(max(0, selection.location - (selection.length == 0 && selection.location > 0 ? 1 : 0)),
                        storage.length - 1)
        return TextStyle.detect(in: storage.attributes(at: index, effectiveRange: nil))
    }

    /// Whether bold / italic are currently active, for toolbar state.
    func currentTraits() -> (bold: Bool, italic: Bool) {
        let font = (typingAttributes[.font] as? NSFont) ?? TextStyle.body.font
        let traits = NSFontManager.shared.traits(of: font)
        return (traits.contains(.boldFontMask), traits.contains(.italicFontMask))
    }
}
