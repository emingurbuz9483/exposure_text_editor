import AppKit

/// The document window and its formatting toolbar.
final class DocumentWindowController: NSWindowController, NSToolbarDelegate {

    private var stylePopUp: NSPopUpButton!
    private var traitsControl: NSSegmentedControl!
    private var alignmentControl: NSSegmentedControl!
    private var indentControl: NSSegmentedControl!

    private var editor: EditorViewController? {
        contentViewController as? EditorViewController
    }

    // MARK: - Construction

    convenience init() {
        // Open tall: this is a writing surface, and vertical room is the point.
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let height = min(max(760, visible.height * 0.92), visible.height)
        let width = min(960, visible.width - 80)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false)
        window.minSize = NSSize(width: 480, height: 320)
        window.titlebarAppearsTransparent = false
        window.isReleasedWhenClosed = false
        window.tabbingMode = .preferred
        window.setFrameAutosaveName("ExposureEditorWindow")

        self.init(window: window)

        let editor = EditorViewController()
        window.contentViewController = editor
        editor.onEditorStateChange = { [weak self] in self?.updateToolbarState() }

        buildToolbar(for: window)
        window.center()
        shouldCascadeWindows = true
    }

    override var document: AnyObject? {
        didSet {
            editor?.representedObject = document
            updateToolbarState()
        }
    }

    // MARK: - Toolbar

    private enum ItemID {
        static let style = NSToolbarItem.Identifier("style")
        static let traits = NSToolbarItem.Identifier("traits")
        static let alignment = NSToolbarItem.Identifier("alignment")
        static let indent = NSToolbarItem.Identifier("indent")
        static let image = NSToolbarItem.Identifier("image")
    }

    private func buildToolbar(for window: NSWindow) {
        buildControls()
        let toolbar = NSToolbar(identifier: "EditorToolbar")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = true
        toolbar.autosavesConfiguration = true
        window.toolbar = toolbar
        window.toolbarStyle = .unified
    }

    private func buildControls() {
        stylePopUp = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 148, height: 24), pullsDown: false)
        for style in TextStyle.allCases {
            stylePopUp.addItem(withTitle: style.displayName)
            stylePopUp.lastItem?.tag = style.rawValue
        }
        stylePopUp.target = self
        stylePopUp.action = #selector(styleChanged(_:))
        stylePopUp.toolTip = "Paragraph style"

        traitsControl = NSSegmentedControl(
            images: [symbol("bold", "B"), symbol("italic", "I"), symbol("underline", "U")],
            trackingMode: .selectAny,
            target: self,
            action: #selector(traitChanged(_:)))
        traitsControl.setToolTip("Bold (⌘B)", forSegment: 0)
        traitsControl.setToolTip("Italic (⌘I)", forSegment: 1)
        traitsControl.setToolTip("Underline (⌘U)", forSegment: 2)

        alignmentControl = NSSegmentedControl(
            images: [symbol("text.alignleft", "◧"), symbol("text.aligncenter", "◫"), symbol("text.alignright", "◨")],
            trackingMode: .selectOne,
            target: self,
            action: #selector(alignmentChanged(_:)))
        alignmentControl.setToolTip("Align left (⌘{)", forSegment: 0)
        alignmentControl.setToolTip("Centre (⌘|)", forSegment: 1)
        alignmentControl.setToolTip("Align right (⌘})", forSegment: 2)

        indentControl = NSSegmentedControl(
            images: [symbol("decrease.indent", "⇤"), symbol("increase.indent", "⇥")],
            trackingMode: .momentary,
            target: self,
            action: #selector(indentChanged(_:)))
        indentControl.setToolTip("Decrease indent (⇧Tab)", forSegment: 0)
        indentControl.setToolTip("Increase indent (Tab)", forSegment: 1)
    }

    /// SF Symbol with a text fallback, so the toolbar still reads correctly if
    /// a symbol name is unavailable.
    private func symbol(_ name: String, _ fallback: String) -> NSImage {
        if let image = NSImage(systemSymbolName: name, accessibilityDescription: fallback) {
            return image
        }
        let size = NSSize(width: 16, height: 16)
        let image = NSImage(size: size, flipped: false) { rect in
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 12),
                .foregroundColor: NSColor.labelColor,
            ]
            let string = fallback as NSString
            let textSize = string.size(withAttributes: attributes)
            string.draw(at: NSPoint(x: (rect.width - textSize.width) / 2,
                                    y: (rect.height - textSize.height) / 2),
                        withAttributes: attributes)
            return true
        }
        image.isTemplate = true
        return image
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [ItemID.style, .flexibleSpace, ItemID.traits, ItemID.alignment, ItemID.indent, ItemID.image]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [ItemID.style, ItemID.traits, ItemID.alignment, ItemID.indent, ItemID.image,
         .flexibleSpace, .space, .sidebarTrackingSeparator]
    }

    func toolbar(_ toolbar: NSToolbar,
                 itemForItemIdentifier identifier: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: identifier)
        switch identifier {
        case ItemID.style:
            item.label = "Style"
            item.view = stylePopUp
        case ItemID.traits:
            item.label = "Format"
            item.view = traitsControl
        case ItemID.alignment:
            item.label = "Alignment"
            item.view = alignmentControl
        case ItemID.indent:
            item.label = "Indent"
            item.view = indentControl
        case ItemID.image:
            item.label = "Image"
            item.image = symbol("photo.badge.plus", "🖼")
            item.target = nil
            item.action = #selector(EditorTextView.insertImage(_:))
            item.toolTip = "Insert image (⇧⌘I)"
        default:
            return nil
        }
        item.paletteLabel = item.label
        return item
    }

    // MARK: - Toolbar actions

    @objc private func styleChanged(_ sender: NSPopUpButton) {
        guard let style = TextStyle(rawValue: sender.selectedTag()) else { return }
        editor?.textView.apply(style)
        focusEditor()
    }

    @objc private func traitChanged(_ sender: NSSegmentedControl) {
        switch sender.selectedSegment {
        case 0: applyFontTrait(.boldFontMask)
        case 1: applyFontTrait(.italicFontMask)
        case 2: NSApp.sendAction(#selector(NSTextView.underline(_:)), to: nil, from: sender)
        default: break
        }
        focusEditor()
        updateToolbarState()
    }

    /// NSFontManager reads the trait to toggle from the sender's tag, and its
    /// change flows back through NSTextView's `changeFont:` — which is what
    /// makes bold and italic undoable for free.
    private func applyFontTrait(_ mask: NSFontTraitMask) {
        let carrier = NSMenuItem()
        carrier.tag = Int(mask.rawValue)
        NSFontManager.shared.addFontTrait(carrier)
    }

    @objc private func alignmentChanged(_ sender: NSSegmentedControl) {
        let selector: Selector
        switch sender.selectedSegment {
        case 1: selector = #selector(NSText.alignCenter(_:))
        case 2: selector = #selector(NSText.alignRight(_:))
        default: selector = #selector(NSText.alignLeft(_:))
        }
        NSApp.sendAction(selector, to: nil, from: sender)
        focusEditor()
    }

    @objc private func indentChanged(_ sender: NSSegmentedControl) {
        let selector = sender.selectedSegment == 1
            ? #selector(EditorTextView.increaseIndent(_:))
            : #selector(EditorTextView.decreaseIndent(_:))
        NSApp.sendAction(selector, to: nil, from: sender)
        focusEditor()
    }

    private func focusEditor() {
        guard let textView = editor?.textView else { return }
        window?.makeFirstResponder(textView)
    }

    // MARK: - Toolbar state

    func updateToolbarState() {
        guard let editor, editor.isViewLoaded, let textView = editor.textView else { return }
        let richText = (document as? Document)?.format.supportsFormatting ?? true

        stylePopUp?.selectItem(withTag: textView.currentTextStyle().rawValue)
        stylePopUp?.isEnabled = richText

        let traits = textView.currentTraits()
        traitsControl?.setSelected(traits.bold, forSegment: 0)
        traitsControl?.setSelected(traits.italic, forSegment: 1)
        traitsControl?.setSelected(isUnderlined(textView), forSegment: 2)
        traitsControl?.isEnabled = richText

        let alignment = (textView.typingAttributes[.paragraphStyle] as? NSParagraphStyle)?.alignment ?? .left
        switch alignment {
        case .center: alignmentControl?.selectedSegment = 1
        case .right: alignmentControl?.selectedSegment = 2
        default: alignmentControl?.selectedSegment = 0
        }
        alignmentControl?.isEnabled = richText
        indentControl?.isEnabled = richText
    }

    private func isUnderlined(_ textView: EditorTextView) -> Bool {
        guard let value = textView.typingAttributes[.underlineStyle] as? Int else { return false }
        return value != 0
    }
}
