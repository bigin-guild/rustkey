import AppKit

enum StatusMark {
    static let height: CGFloat = 12
    private static let gap: CGFloat = 4

    static var font: NSFont {
        NSFont.systemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .semibold)
    }

    struct Layout {
        let size: NSSize
        let baseline: CGFloat
        let markRect: NSRect
        let textOrigin: NSPoint
    }

    static func load(from url: URL) -> NSImage? {
        guard let image = NSImage(contentsOf: url), image.size.height > 0 else {
            return nil
        }
        image.isTemplate = true
        image.size = NSSize(width: height * image.size.width / image.size.height, height: height)
        return image
    }

    enum Content {
        case image(NSImage)
        case title(String)
    }

    static func content(for mode: InputMode, mark: NSImage?, showMark: Bool) -> Content {
        guard showMark, let mark else {
            return .title(title(for: mode))
        }
        return .image(image(for: mode, mark: mark))
    }

    static func title(for mode: InputMode) -> String {
        AppState.statusTitle(for: mode)
    }

    // The button centres an image and a title separately, so they never line
    // up; drawn into one image, the mark is centred on the title's capitals.
    static func layout(markSize: NSSize, text: String) -> Layout {
        let textSize = (text as NSString).size(withAttributes: [.font: font])
        let capMiddle = font.capHeight / 2
        let baseline = ceil(max(-font.descender, markSize.height / 2 - capMiddle))
        let markRect = NSRect(
            x: 0,
            y: baseline + capMiddle - markSize.height / 2,
            width: markSize.width,
            height: markSize.height
        )
        let textOrigin = NSPoint(x: markRect.maxX + gap, y: baseline + font.descender)
        return Layout(
            size: NSSize(
                width: ceil(textOrigin.x + textSize.width),
                height: max(ceil(textOrigin.y + textSize.height), ceil(markRect.maxY))
            ),
            baseline: baseline,
            markRect: markRect,
            textOrigin: textOrigin
        )
    }

    // A template image, so the menu bar tints mark and text for light, dark
    // and the selected state.
    static func image(for mode: InputMode, mark: NSImage) -> NSImage {
        let text = title(for: mode)
        let layout = layout(markSize: mark.size, text: text)
        let image = NSImage(size: layout.size, flipped: false) { _ in
            mark.draw(in: layout.markRect)
            (text as NSString).draw(
                at: layout.textOrigin,
                withAttributes: [.font: font, .foregroundColor: NSColor.black]
            )
            return true
        }
        image.isTemplate = true
        return image
    }
}
