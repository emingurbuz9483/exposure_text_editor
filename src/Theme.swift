import AppKit

/// Visual constants for the editor. Kept in one place so the "page" metrics and
/// the chrome colours stay consistent between the window, the toolbar and the
/// status bar.
enum Theme {

    // MARK: - Page metrics

    /// Maximum width of the writing column. Beyond this the page gets side
    /// padding instead of longer lines — long measure is hard to read.
    static let maxTextWidth: CGFloat = 700

    /// Minimum breathing room on either side when the window is narrow.
    static let minSidePadding: CGFloat = 26

    /// Space above the first line and below the last. Generous on purpose: it
    /// is the margin of the page, and it keeps the line you are typing off the
    /// bottom edge of the window.
    static let verticalPadding: CGFloat = 64

    /// Widest an image may be drawn — the full width of the writing column.
    static var maxImageWidth: CGFloat { maxTextWidth - 2 * minSidePadding }

    /// Smallest an image may be shrunk to, so it can never vanish.
    static let minImageWidth: CGFloat = 48

    /// Tallest an image is placed at by default. Without this a portrait photo
    /// arrives taller than the window and hides the text around it.
    static let maxInitialImageHeight: CGFloat = 420

    /// One indent step, matching the default tab stop interval.
    static let indentStep: CGFloat = 36

    // MARK: - Document colours
    //
    // Document text is always stored as pure black on white so that saved RTF
    // is portable and looks correct in every other app. Night Paper changes how
    // the page is *displayed*, never what is written to disk.

    static let documentTextColor = NSColor.black
    static let paperColor = NSColor.white

    // MARK: - Fonts

    /// Body font for rich text documents. Helvetica Neue is present on every
    /// Mac and round-trips through RTF cleanly, unlike the hidden system font.
    static func documentFont(size: CGFloat, bold: Bool = false) -> NSFont {
        let name = bold ? "HelveticaNeue-Bold" : "HelveticaNeue"
        return NSFont(name: name, size: size)
            ?? NSFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
    }

    /// Medium weight, used for subheadings.
    static func documentFontMedium(size: CGFloat) -> NSFont {
        NSFont(name: "HelveticaNeue-Medium", size: size)
            ?? NSFont.systemFont(ofSize: size, weight: .medium)
    }

    /// Monospaced font used when editing source-code style files.
    static func codeFont(size: CGFloat) -> NSFont {
        NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
    }

    // MARK: - Chrome

    static let statusFont = NSFont.systemFont(ofSize: 11, weight: .regular)
    static let statusColor = NSColor.secondaryLabelColor
    static let statusHighlightColor = NSColor.tertiaryLabelColor
}
