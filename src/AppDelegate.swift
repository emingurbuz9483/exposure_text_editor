import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var shortcutsPanel: ShortcutsPanel?

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Instantiating the document controller before launch finishes is what
        // wires up New/Open/Recents and the restore-after-quit behaviour.
        let controller = NSDocumentController.shared
        // Autosave runs two seconds after you stop typing.
        controller.autosavingDelay = 2.0

        NSApp.mainMenu = buildMainMenu()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: - Menus

    private func buildMainMenu() -> NSMenu {
        let main = NSMenu()
        main.addItem(appMenuItem())
        main.addItem(fileMenuItem())
        main.addItem(editMenuItem())
        main.addItem(formatMenuItem())
        main.addItem(viewMenuItem())
        main.addItem(windowMenuItem())
        main.addItem(helpMenuItem())
        return main
    }

    private func item(_ title: String,
                      _ action: Selector?,
                      _ key: String = "",
                      _ modifiers: NSEvent.ModifierFlags = .command,
                      tag: Int = 0,
                      target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.tag = tag
        if let target { item.target = target }
        return item
    }

    private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let container = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        items.forEach { menu.addItem($0) }
        container.submenu = menu
        return container
    }

    private func appMenuItem() -> NSMenuItem {
        let name = "Exposure Text Editor"
        let services = NSMenu(title: "Services")
        NSApp.servicesMenu = services

        let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
        servicesItem.submenu = services

        let hideOthers = item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option])

        return submenu(name, [
            item("About \(name)", #selector(showAbout(_:)), target: self),
            .separator(),
            servicesItem,
            .separator(),
            item("Hide \(name)", #selector(NSApplication.hide(_:)), "h"),
            hideOthers,
            item("Show All", #selector(NSApplication.unhideAllApplications(_:))),
            .separator(),
            item("Quit \(name)", #selector(NSApplication.terminate(_:)), "q"),
        ])
    }

    private func fileMenuItem() -> NSMenuItem {
        // AppKit finds and populates the recents menu by looking for an item
        // with the `clearRecentDocuments:` action inside it.
        let recents = NSMenu(title: "Open Recent")
        recents.addItem(item("Clear Menu", NSSelectorFromString("clearRecentDocuments:")))
        let recentsItem = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        recentsItem.submenu = recents

        return submenu("File", [
            item("New", #selector(NSDocumentController.newDocument(_:)), "n"),
            item("Open…", #selector(NSDocumentController.openDocument(_:)), "o"),
            recentsItem,
            .separator(),
            item("Close", #selector(NSWindow.performClose(_:)), "w"),
            item("Save…", #selector(NSDocument.save(_:)), "s"),
            item("Save As…", #selector(NSDocument.saveAs(_:)), "s", [.command, .shift]),
            item("Duplicate", #selector(NSDocument.duplicate(_:)), "s", [.command, .option, .shift]),
            item("Revert to Saved", #selector(NSDocument.revertToSaved(_:))),
            .separator(),
            item("Page Setup…", #selector(NSDocument.runPageLayout(_:)), "p", [.command, .shift]),
            item("Print…", #selector(NSDocument.printDocument(_:)), "p"),
        ])
    }

    private func editMenuItem() -> NSMenuItem {
        let find = submenu("Find", [
            item("Find…", #selector(NSTextView.performFindPanelAction(_:)), "f", tag: 1),
            item("Find Next", #selector(NSTextView.performFindPanelAction(_:)), "g", tag: 2),
            item("Find Previous", #selector(NSTextView.performFindPanelAction(_:)), "g", [.command, .shift], tag: 3),
            item("Use Selection for Find", #selector(NSTextView.performFindPanelAction(_:)), "e", tag: 7),
            item("Jump to Selection", #selector(NSTextView.centerSelectionInVisibleArea(_:)), "j"),
        ])

        let spelling = submenu("Spelling and Grammar", [
            item("Show Spelling and Grammar", #selector(NSText.showGuessPanel(_:)), ":"),
            item("Check Document Now", #selector(NSText.checkSpelling(_:)), ";"),
            .separator(),
            item("Check Spelling While Typing", #selector(NSTextView.toggleContinuousSpellChecking(_:)), ""),
        ])

        return submenu("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Paste and Match Style", #selector(NSTextView.pasteAsPlainText(_:)), "v", [.command, .option, .shift]),
            item("Delete", #selector(NSText.delete(_:)), ""),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
            .separator(),
            find,
            spelling,
        ])
    }

    private func formatMenuItem() -> NSMenuItem {
        let styleItems = TextStyle.allCases.map { style -> NSMenuItem in
            // ⌥⌘1 Title, ⌥⌘2 Heading, ⌥⌘3 Subheading, ⌥⌘0 Body.
            let key = style == .body ? "0" : String(style.rawValue + 1)
            return item(style.displayName,
                        #selector(EditorTextView.applyTextStyle(_:)),
                        key,
                        [.command, .option],
                        tag: style.rawValue)
        }

        let alignment = submenu("Alignment", [
            item("Align Left", #selector(NSText.alignLeft(_:)), "{"),
            item("Centre", #selector(NSText.alignCenter(_:)), "|"),
            item("Align Right", #selector(NSText.alignRight(_:)), "}"),
            item("Justify", #selector(NSTextView.alignJustified(_:)), ""),
        ])

        let bold = item("Bold", #selector(NSFontManager.addFontTrait(_:)), "b",
                        tag: Int(NSFontTraitMask.boldFontMask.rawValue), target: NSFontManager.shared)
        let italic = item("Italic", #selector(NSFontManager.addFontTrait(_:)), "i",
                          tag: Int(NSFontTraitMask.italicFontMask.rawValue), target: NSFontManager.shared)

        return submenu("Format", [
            submenu("Style", styleItems),
            .separator(),
            bold,
            italic,
            item("Underline", #selector(NSText.underline(_:)), "u"),
            .separator(),
            alignment,
            item("Increase Indent", #selector(EditorTextView.increaseIndent(_:)), "]"),
            item("Decrease Indent", #selector(EditorTextView.decreaseIndent(_:)), "["),
            .separator(),
            item("Insert Image…", #selector(EditorTextView.insertImage(_:)), "i", [.command, .shift]),
            submenu("Image", [
                item("Larger", #selector(EditorTextView.makeImageLarger(_:)), "+"),
                item("Smaller", #selector(EditorTextView.makeImageSmaller(_:)), "-"),
                .separator(),
                item("Fit to Page Width", #selector(EditorTextView.fitImageToPage(_:))),
                item("Actual Size", #selector(EditorTextView.imageActualSize(_:))),
            ]),
        ])
    }

    private func viewMenuItem() -> NSMenuItem {
        return submenu("View", [
            item("Night Paper", #selector(EditorViewController.toggleNightPaper(_:)), "n", [.command, .control]),
            .separator(),
            item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])
    }

    private func windowMenuItem() -> NSMenuItem {
        let windowMenuItem = submenu("Window", [
            item("Minimise", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Zoom", #selector(NSWindow.performZoom(_:))),
            .separator(),
            item("Bring All to Front", #selector(NSApplication.arrangeInFront(_:))),
        ])
        NSApp.windowsMenu = windowMenuItem.submenu
        return windowMenuItem
    }

    private func helpMenuItem() -> NSMenuItem {
        let helpItem = submenu("Help", [
            item("Keyboard Shortcuts", #selector(showShortcuts(_:)), "/", target: self),
        ])
        NSApp.helpMenu = helpItem.submenu
        return helpItem
    }

    // MARK: - Actions

    @objc private func showAbout(_ sender: Any?) {
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Exposure Text Editor",
            .init(rawValue: "Copyright"): "A small, native rich text editor.",
        ])
    }

    @objc private func showShortcuts(_ sender: Any?) {
        if shortcutsPanel == nil {
            shortcutsPanel = ShortcutsPanel()
        }
        shortcutsPanel?.showWindow(sender)
        shortcutsPanel?.window?.makeKeyAndOrderFront(sender)
    }
}
