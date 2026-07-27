# Exposure Text Editor

A small, fast, native macOS text editor. Write anything from a shopping list to
a formatted document with headings and pictures, and save it as any file type
you like.

No Electron, no web view, no dependencies — the whole app is **332 KB**.

![built with Swift](https://img.shields.io/badge/Swift-AppKit-orange)
![size](https://img.shields.io/badge/app%20size-332%20KB-brightgreen)

---

## Getting it running

You need a Mac with the Xcode command line tools installed. Nothing else.

```bash
git clone https://github.com/emingurbuz9483/exposure_text_editor.git
cd exposure_text_editor
./build.sh
open "build/Exposure Text Editor.app"
```

If you want the app permanently, drag `build/Exposure Text Editor.app` into your
`/Applications` folder.

> **"Apple could not verify this app"** — the app is signed with an ad-hoc
> signature rather than a paid developer certificate. Right-click the app and
> choose **Open**, then confirm. You only need to do this once.

---

## The first minute

The editor opens with a blank page. Start typing.

1. Type a line, then press **⌥⌘1** — it becomes a Title.
2. Press **Return** and **⌥⌘0** to go back to Body text.
3. Select a word and press **⌘B** for bold.
4. Press **⇧⌘I** to drop in a picture.
5. Press **⌘S** to save. Pick a name and a file type.

You never have to remember to save again after that — see
[Saving](#saving-and-file-types) below.

---

## Writing

### Text styles

Four paragraph styles, like the style menu in Google Docs. Pick one from the
toolbar dropdown, or from **Format ▸ Style**, or with the keyboard:

| Style | Shortcut | Looks like |
| --- | --- | --- |
| Title | **⌥⌘1** | 30pt bold |
| Heading | **⌥⌘2** | 22pt bold |
| Subheading | **⌥⌘3** | 17pt medium |
| Body | **⌥⌘0** | 14pt regular |

The style applies to the whole paragraph the cursor is in. Select several
paragraphs to change them all at once. The toolbar dropdown always shows the
style your cursor is currently sitting in.

### Bold, italic, underline

**⌘B**, **⌘I**, **⌘U** — on the selection, or on whatever you type next if
nothing is selected. They work on top of any style, so you can bold a single
word inside a heading.

### Alignment

**⌘{** left, **⌘|** centre, **⌘}** right. Also under **Format ▸ Alignment**,
which additionally has Justify.

### Indentation and the Tab key

Tab does what you would expect in a document:

- Cursor at the **start of a line** → Tab pushes that whole line forward.
- Cursor in the **middle of a line** → Tab inserts a tab stop, like a typewriter.
- **Several lines selected** → Tab indents all of them together.
- **⇧Tab** always pulls the line back.
- **⌘]** and **⌘[** do the same thing from the keyboard, wherever the cursor is.

In a plain text or source-code file (`.txt`, `.py`, `.json` …) Tab inserts a real
tab character instead, because paragraph indentation is not something a `.py`
file can store.

### Undo

**⌘Z** and **⇧⌘Z**. This covers everything, not just typing — applying a
heading, indenting a paragraph and resizing a picture are all undoable, and a
whole image drag counts as a single step.

---

## Images

### Adding one

Any of these work:

- **⇧⌘I**, or **Format ▸ Insert Image…**
- **Drag** an image file straight onto the page
- **Copy and paste** an image from anywhere

The picture is placed where your cursor is, and scaled down to fit the page. A
tall portrait photo is capped in height so it does not swallow the whole window.

### Resizing one

**Click the image.** A frame appears around it with a round handle in the
bottom-right corner.

- **Drag the handle** to resize it live.
- **⌘+** (or **⌘=**) to make it bigger, **⌘-** to make it smaller.
- **Format ▸ Image ▸ Fit to Page Width** to fill the column.
- **Format ▸ Image ▸ Actual Size** to go back to the photo's own size.

The proportions are always kept, so pictures never come out stretched. An image
can't be made wider than the page or shrunk away to nothing.

### A note on file types

Images can only be stored in **Rich Text with Images (`.rtfd`)**. If you insert a
picture into a brand new document, the editor quietly switches to that format for
you. If your document is already saved as `.rtf` or as plain text, the status bar
will tell you that the image won't be kept — use **File ▸ Save As…** and choose
Rich Text with Images.

---

## Saving and file types

### Autosave

**You do not need to press ⌘S.** Two seconds after you stop typing, your work is
saved. The bottom-right of the window tells you where things stand:

| It says | Meaning |
| --- | --- |
| `Draft` | Never saved to a file yet — but still kept safely, and it will come back if the app quits unexpectedly |
| `Saving soon…` | You have unsaved edits; they'll be written in a moment |
| `Saving…` | Writing to disk right now |
| `Saved` / `All changes saved` | Everything is on disk |

### Choosing a file type

**⌘S** the first time (or **⇧⌘S** any time) opens the save panel with a **File
Format** menu:

| Format | Use it for | Keeps formatting? | Keeps images? |
| --- | --- | --- | --- |
| **Rich Text** (`.rtf`) | Formatted documents to share | Yes | No |
| **Rich Text with Images** (`.rtfd`) | Documents with pictures | Yes | Yes |
| **Plain Text** (`.txt`) | Notes, code, config, data | No | No |

You are not limited to those three extensions. Choose **Plain Text** and type any
filename you want — `notes.md`, `script.py`, `data.json`, `hosts`, anything. The
editor writes exactly the characters you see.

### Opening files

**⌘O** opens anything. `.rtf` and `.rtfd` open as formatted documents; everything
else opens as text you can edit. Source files get a monospaced font
automatically.

Files that are not UTF-8 — including Turkish Windows-1254 text — are detected and
read correctly, and saved back in **the same encoding** they came in with, so
opening someone's old file doesn't silently rewrite it.

---

## The view

- **⌃⌘N — Night Paper.** Dims the page for writing at night. This only changes
  what you see; the file on disk stays normal black-on-white text, so it looks
  right for everyone you send it to.
- **⌃⌘F** — full screen.
- The page scrolls continuously and grows as you write. There are no page breaks.

---

## All keyboard shortcuts

Press **⌘/** inside the app for this list at any time.

| | |
| --- | --- |
| **File** | |
| ⌘N | New document |
| ⌘O | Open any file |
| ⌘S / ⇧⌘S | Save / Save As |
| ⌘P | Print |
| ⌘W | Close |
| **Editing** | |
| ⌘Z / ⇧⌘Z | Undo / Redo |
| ⌘X ⌘C ⌘V | Cut / Copy / Paste |
| ⌥⇧⌘V | Paste and match style |
| ⌘A | Select all |
| ⌘F | Find |
| ⌘G / ⇧⌘G | Find next / previous |
| **Formatting** | |
| ⌘B / ⌘I / ⌘U | Bold / Italic / Underline |
| ⌥⌘1 ⌥⌘2 ⌥⌘3 ⌥⌘0 | Title / Heading / Subheading / Body |
| ⌘{ ⌘\| ⌘} | Align left / centre / right |
| Tab / ⇧Tab | Indent / outdent |
| ⌘] / ⌘[ | Increase / decrease indent |
| **Images** | |
| ⇧⌘I | Insert image |
| ⌘+ or ⌘= | Make the selected image larger |
| ⌘- | Make it smaller |
| **View** | |
| ⌃⌘N | Night Paper |
| ⌃⌘F | Full screen |
| ⌘/ | This shortcut list |

---

## Görev tanımı karşılığı

| Gereksinim | Durum | Nasıl |
| --- | --- | --- |
| Herhangi bir dosya tipinde text yazı yazabiliyor mu? | ✅ | `.rtf` ve `.rtfd` zengin metin; **diğer tüm uzantılar** (`.txt`, `.md`, `.py`, `.json`, `.csv`, `.log`, uzantısız dosyalar) düz metin olarak açılıp kaydediliyor. UTF-8 olmayan dosyalar (Windows-1254 dâhil) doğru okunuyor ve **aynı kodlamayla** geri yazılıyor. |
| italic, bold, header/title/body tip yazı türleri | ✅ | ⌘B / ⌘I / ⌘U ve Title / Heading / Subheading / Body stilleri (⌥⌘1–3, ⌥⌘0). Araç çubuğundaki açılır menü imlecin bulunduğu stili gösterir. |
| undo/redo | ✅ | ⌘Z / ⇧⌘Z. Sadece yazma değil, **biçimlendirme, girinti ve resim boyutlandırma da** geri alınabiliyor. |
| Auto-save | ✅ | `NSDocument` autosave-in-place. Yazmayı bıraktıktan 2 sn sonra kaydeder. Hiç kaydedilmemiş belgeler taslak olarak saklanır, çökme sonrası geri gelir. Durum çubuğu "Saving… / Saved" gösterir. |
| Shortcutlar | ✅ | Tam menü çubuğu + ⌘/ ile açılan kısayol listesi. |
| Tab tuşu satırı ileri itiyor mu? | ✅ | Satır başındayken veya çok satırlı seçimde paragrafı bir adım girintiler; satır ortasında tab durağı ekler. ⇧Tab geri alır. Kod/düz metin dosyalarında gerçek `\t` karakteri yazar. |
| **Bonus:** Resim eklenebiliyor mu? | ✅ | ⇧⌘I, sürükle-bırak veya yapıştır. Resme tıklayınca çerçeve ve sağ alt köşede tutamaç çıkar; **tutamacı sürükleyerek** ya da **⌘+ / ⌘-** ile boyutlandırılır. En-boy oranı korunur, tek adımda geri alınır, kaydedilince boyut korunur. |
| **Bonus:** Tüm program 2 MB'dan küçük mü? | ✅ | **332 KB** — sınırın %16'sı. `build.sh` her derlemede doğrular, aşılırsa derleme hata verir. |

---

## For developers

### Building and testing

```bash
./build.sh   # compiles, makes the .app, checks it is under 2 MB
./test.sh    # 77 headless checks
```

There is no Xcode project and no package manifest — `build.sh` calls `swiftc`
directly and assembles the bundle by hand.

### Why native AppKit

The 2 MB target decides the architecture. Electron ships a ~150 MB Chromium;
Tauri lands around 4–8 MB on macOS. A `swiftc`-compiled AppKit binary is 244 KB,
and it wins on correctness too — `NSTextView` and `NSDocument` provide undo/redo,
autosave-in-place, crash recovery, RTFD image embedding, find, spell check and
printing as real system behaviour rather than reimplementations.

### Source layout

| File | Responsibility |
| --- | --- |
| `src/Document.swift` | `NSDocument`: format detection, encoding sniffing, read/write, autosave state, image sizes |
| `src/TextStyle.swift` | Title / Heading / Subheading / Body — applying and detecting |
| `src/EditorTextView.swift` | The writing surface: tab handling, indentation, styles, images and resizing |
| `src/EditorViewController.swift` | Page layout, status bar, Night Paper |
| `src/DocumentWindowController.swift` | Window and formatting toolbar |
| `src/AppDelegate.swift` | Menu bar, built entirely in code |
| `src/ShortcutsPanel.swift` | The ⌘/ shortcut reference |

### Decisions worth knowing

**Styles are plain font attributes, not custom ones.** A custom attribute key
would be dropped the moment the document is written to RTF. Title is "30pt bold"
and `TextStyle.detect` reads the style back from the size, so styles survive
save/open *and* the file opens correctly in TextEdit, Pages or Word.

**Formatting changes are undoable because they go through `shouldChangeText`.**
`NSTextView` registers undo for typing automatically but not for attribute-only
edits. Every style and indent change is wrapped in
`shouldChangeText(inRanges:replacementStrings:)`, which is also what marks the
document dirty so autosave picks it up.

**Bold and italic route through `NSFontManager.addFontTrait`.** That is the
standard Cocoa path — it flows back through `NSTextView.changeFont:`, so it
toggles correctly across mixed selections and is undoable for free.

**The TextKit 1 stack is built storage → layout manager → container → view.** An
`NSLayoutManager` with no text storage is an incomplete stack, and `NSTextView`
then reports a `nil` layout manager and silently refuses to edit.

**An image goes where the caret is.** Presenting the file chooser takes first
responder away from the text view, which collapses the selection to the start of
the document, so the insertion point is captured before the sheet opens and
restored afterwards.

**The selection outline measures the image, not the line.**
`boundingRect(forGlyphRange:)` returns the whole line fragment, which is taller
than the picture, so the outline and drag handle are positioned from the baseline
and the attachment's own size.

**Image sizes are stored beside the text.** RTFD records how large an image is
drawn, but AppKit's reader discards those values and returns the attachment at
full pixel size. The chosen sizes are written into the `.rtfd` package as a small
property list in document order. Nothing is re-encoded, so resizing costs no image
quality, and other apps simply ignore the extra file.

### Tests

`./test.sh` builds the app sources against a headless harness and covers the
things most likely to break quietly: RTF/RTFD/plain round-trips, bold and Title
surviving a save-and-reopen, image scaling and embedding, non-UTF-8 decoding,
tab-vs-indent behaviour, undo/redo of formatting, image resizing (aspect ratio,
clamping, undo, persistence), and that the editing surface is genuinely wired to
the document — clicking the middle of the page must land on the text view and
typed text must reach the document.

```
77/77 checks passed
```
