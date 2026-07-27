import AppKit

/// The paragraph-level styles offered by the editor: Title / Heading /
/// Subheading / Body, mirroring the style menu in Google Docs.
///
/// Styles are expressed purely as ordinary font + paragraph attributes rather
/// than a custom attribute key. That is deliberate: custom attributes are
/// dropped when an attributed string is serialised to RTF, whereas font size
/// and weight survive. `detect(...)` reads the style back out of those
/// attributes, so a document keeps its styles across save/open and opens
/// correctly in TextEdit, Word or Pages.
enum TextStyle: Int, CaseIterable {
    case title = 0
    case heading = 1
    case subheading = 2
    case body = 3

    var displayName: String {
        switch self {
        case .title: return "Title"
        case .heading: return "Heading"
        case .subheading: return "Subheading"
        case .body: return "Body"
        }
    }

    var pointSize: CGFloat {
        switch self {
        case .title: return 30
        case .heading: return 22
        case .subheading: return 17
        case .body: return 14
        }
    }

    var font: NSFont {
        switch self {
        case .title, .heading: return Theme.documentFont(size: pointSize, bold: true)
        case .subheading: return Theme.documentFontMedium(size: pointSize)
        case .body: return Theme.documentFont(size: pointSize)
        }
    }

    /// Vertical rhythm: headings get air above them, body text below.
    private var spacingBefore: CGFloat {
        switch self {
        case .title: return 0
        case .heading: return 18
        case .subheading: return 12
        case .body: return 0
        }
    }

    private var spacingAfter: CGFloat {
        switch self {
        case .title: return 10
        case .heading: return 6
        case .subheading: return 4
        case .body: return 9
        }
    }

    private var lineHeightMultiple: CGFloat {
        self == .body ? 1.28 : 1.12
    }

    /// Paragraph style for this text style, preserving any indentation and
    /// alignment already applied to the paragraph.
    func paragraphStyle(basedOn existing: NSParagraphStyle?) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.setParagraphStyle(TextStyle.baseParagraphStyle)
        if let existing {
            style.firstLineHeadIndent = existing.firstLineHeadIndent
            style.headIndent = existing.headIndent
            style.alignment = existing.alignment
        }
        style.paragraphSpacingBefore = spacingBefore
        style.paragraphSpacing = spacingAfter
        style.lineHeightMultiple = lineHeightMultiple
        return style
    }

    /// The paragraph style every new paragraph starts from. Tab stops are set
    /// on an even interval so a literal tab character visibly pushes text
    /// forward by exactly one indent step.
    static let baseParagraphStyle: NSParagraphStyle = {
        let style = NSMutableParagraphStyle()
        style.tabStops = (1...24).map {
            NSTextTab(textAlignment: .left, location: CGFloat($0) * Theme.indentStep, options: [:])
        }
        style.defaultTabInterval = Theme.indentStep
        style.lineHeightMultiple = 1.28
        style.paragraphSpacing = 9
        return style
    }()

    /// Attributes for a brand new, empty document.
    static var defaultTypingAttributes: [NSAttributedString.Key: Any] {
        [
            .font: TextStyle.body.font,
            .foregroundColor: Theme.documentTextColor,
            .paragraphStyle: TextStyle.body.paragraphStyle(basedOn: nil),
        ]
    }

    // MARK: - Applying

    /// Applies the style to `range`, keeping the bold/italic traits the author
    /// has already applied inside the paragraph.
    func apply(to storage: NSTextStorage, range: NSRange) {
        let manager = NSFontManager.shared

        // Font: rebuild at the style's size/weight, then re-add any italic (and
        // any bold beyond what the style itself provides) found in each run.
        storage.enumerateAttribute(.font, in: range, options: []) { value, subrange, _ in
            var newFont = self.font
            if let old = value as? NSFont {
                let oldTraits = manager.traits(of: old)
                if oldTraits.contains(.italicFontMask) {
                    newFont = manager.convert(newFont, toHaveTrait: .italicFontMask)
                }
                // Body text that was manually bolded stays bold.
                if oldTraits.contains(.boldFontMask), self == .body {
                    newFont = manager.convert(newFont, toHaveTrait: .boldFontMask)
                }
            }
            storage.addAttribute(.font, value: newFont, range: subrange)
        }

        // Paragraph style, per paragraph, so indentation is preserved.
        let text = storage.string as NSString
        var location = range.location
        let end = NSMaxRange(range)
        repeat {
            let paragraph = text.paragraphRange(for: NSRange(location: location, length: 0))
            let existing = storage.length > paragraph.location
                ? storage.attribute(.paragraphStyle, at: paragraph.location, effectiveRange: nil) as? NSParagraphStyle
                : nil
            storage.addAttribute(.paragraphStyle,
                                 value: self.paragraphStyle(basedOn: existing),
                                 range: paragraph)
            location = NSMaxRange(paragraph)
        } while location < end && location < text.length

        storage.addAttribute(.foregroundColor, value: Theme.documentTextColor, range: range)
    }

    /// Typing attributes so that continuing to type keeps the style — this is
    /// what makes applying a style to an empty paragraph work.
    func typingAttributes(basedOn existing: [NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any] {
        var attributes = existing
        attributes[.font] = font
        attributes[.foregroundColor] = Theme.documentTextColor
        attributes[.paragraphStyle] = paragraphStyle(basedOn: existing[.paragraphStyle] as? NSParagraphStyle)
        return attributes
    }

    // MARK: - Detecting

    /// Infers the style at a location from the font size actually in use, so
    /// the Format menu and toolbar can show what the caret is sitting in.
    static func detect(in attributes: [NSAttributedString.Key: Any]) -> TextStyle {
        guard let font = attributes[.font] as? NSFont else { return .body }
        return detect(size: font.pointSize)
    }

    static func detect(size: CGFloat) -> TextStyle {
        // Nearest declared size wins, so a slightly-off imported document still
        // maps onto a sensible style.
        var best: TextStyle = .body
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for style in TextStyle.allCases {
            let distance = abs(style.pointSize - size)
            if distance < bestDistance {
                bestDistance = distance
                best = style
            }
        }
        return bestDistance <= 3 ? best : .body
    }
}
