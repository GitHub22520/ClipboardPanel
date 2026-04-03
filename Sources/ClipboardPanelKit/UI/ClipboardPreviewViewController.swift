import AppKit
import Foundation

@MainActor
final class ClipboardPreviewViewController: NSViewController {
    private enum Layout {
        static let width: CGFloat = 320
        static let height: CGFloat = 240
        static let imageMaxWidth: CGFloat = 288
        static let imageMaxHeight: CGFloat = 176
    }

    var onPointerEntered: (() -> Void)?
    var onPointerExited: (() -> Void)?

    private let item: ClipboardItem
    private let content: ClipboardPreviewContent

    private let titleField = NSTextField(labelWithString: "")
    private let subtitleField = NSTextField(labelWithString: "")
    private let contentContainer = HoverTrackingView()

    init(item: ClipboardItem, content: ClipboardPreviewContent) {
        self.item = item
        self.content = content
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func loadView() {
        let rootView = HoverTrackingView(frame: NSRect(x: 0, y: 0, width: Layout.width, height: Layout.height))
        rootView.onAppearanceChanged = { [weak self] in
            self?.refreshAppearance()
        }
        view = rootView
        buildView()
    }

    private func buildView() {
        guard let rootView = view as? HoverTrackingView else { return }

        rootView.wantsLayer = true
        rootView.layer?.cornerRadius = 14
        rootView.onPointerEntered = { [weak self] in self?.onPointerEntered?() }
        rootView.onPointerExited = { [weak self] in self?.onPointerExited?() }

        titleField.translatesAutoresizingMaskIntoConstraints = false
        titleField.font = .systemFont(ofSize: 14, weight: .semibold)
        titleField.stringValue = item.previewText
        titleField.maximumNumberOfLines = 2
        titleField.lineBreakMode = .byTruncatingTail

        subtitleField.translatesAutoresizingMaskIntoConstraints = false
        subtitleField.font = .systemFont(ofSize: 11)
        subtitleField.textColor = .secondaryLabelColor
        subtitleField.stringValue = item.detailText
        subtitleField.maximumNumberOfLines = 2
        subtitleField.lineBreakMode = .byTruncatingTail

        let headerStack = NSStackView(views: [titleField, subtitleField])
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.orientation = .vertical
        headerStack.alignment = .leading
        headerStack.spacing = 6

        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false

        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.onPointerEntered = { [weak self] in self?.onPointerEntered?() }
        contentContainer.onPointerExited = { [weak self] in self?.onPointerExited?() }

        let contentView = makeContentView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(contentView)

        rootView.addSubview(headerStack)
        rootView.addSubview(separator)
        rootView.addSubview(contentContainer)

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: rootView.topAnchor, constant: 16),
            headerStack.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 18),
            headerStack.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -18),

            separator.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 12),
            separator.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 16),
            separator.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -16),

            contentContainer.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 12),
            contentContainer.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 16),
            contentContainer.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -16),
            contentContainer.bottomAnchor.constraint(equalTo: rootView.bottomAnchor, constant: -16),

            contentView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])

        applyAppearance()
        preferredContentSize = NSSize(width: Layout.width, height: Layout.height)
    }

    private func makeContentView() -> NSView {
        switch content {
        case .plainText(let text):
            return makeTextView(text: text, attributedText: nil)
        case .attributedText(let text):
            return makeTextView(text: nil, attributedText: text)
        case .image(let image):
            return makeImageView(image: image)
        case .summary(let text):
            return makeSummaryView(text: text)
        }
    }

    private func makeTextView(text: String?, attributedText: NSAttributedString?) -> NSView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true

        let textView = NSTextView()
        textView.drawsBackground = false
        textView.isEditable = false
        textView.isSelectable = true
        textView.isRichText = true
        textView.importsGraphics = true
        textView.textContainerInset = NSSize(width: 2, height: 6)
        textView.textContainer?.lineFragmentPadding = 4
        textView.textContainer?.widthTracksTextView = true
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = true
        textView.autoresizingMask = [.width]

        if let attributedText {
            textView.textStorage?.setAttributedString(attributedText)
        } else {
            textView.string = text ?? ""
            textView.font = .systemFont(ofSize: 13)
            textView.textColor = .labelColor
        }

        scrollView.documentView = textView
        return scrollView
    }

    private func makeImageView(image: NSImage) -> NSView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true

        let imageView = NSImageView()
        imageView.image = image
        imageView.imageScaling = .scaleProportionallyUpOrDown
        let constrainedSize = constrainedImageSize(for: image.size)
        imageView.frame = NSRect(origin: .zero, size: constrainedSize)

        let container = NSView(frame: NSRect(origin: .zero, size: constrainedSize))
        imageView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(imageView)

        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: container.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            imageView.widthAnchor.constraint(equalToConstant: constrainedSize.width),
            imageView.heightAnchor.constraint(equalToConstant: constrainedSize.height)
        ])

        scrollView.documentView = container
        return scrollView
    }

    private func makeSummaryView(text: String) -> NSView {
        let textField = NSTextField(wrappingLabelWithString: text)
        textField.font = .systemFont(ofSize: 13)
        textField.textColor = .secondaryLabelColor
        textField.maximumNumberOfLines = 0
        return textField
    }

    private func constrainedImageSize(for imageSize: NSSize) -> NSSize {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return NSSize(width: Layout.imageMaxWidth, height: Layout.imageMaxHeight)
        }

        let widthRatio = Layout.imageMaxWidth / imageSize.width
        let heightRatio = Layout.imageMaxHeight / imageSize.height
        let scale = min(widthRatio, heightRatio, 1)

        return NSSize(
            width: floor(imageSize.width * scale),
            height: floor(imageSize.height * scale)
        )
    }

    private func applyAppearance() {
        titleField.textColor = .labelColor
        subtitleField.textColor = .secondaryLabelColor
    }

    private func refreshAppearance() {
        applyAppearance()
        view.needsDisplay = true
    }
}

@MainActor
private final class HoverTrackingView: NSView {
    var onPointerEntered: (() -> Void)?
    var onPointerExited: (() -> Void)?
    var onAppearanceChanged: (() -> Void)?

    private var trackingAreaRef: NSTrackingArea?

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        guard let layer else { return }
        var backgroundColor = NSColor.windowBackgroundColor.cgColor
        effectiveAppearance.performAsCurrentDrawingAppearance {
            backgroundColor = NSColor.windowBackgroundColor.cgColor
        }
        layer.backgroundColor = backgroundColor
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }

        let trackingAreaRef = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(trackingAreaRef)
        self.trackingAreaRef = trackingAreaRef
    }

    override func mouseEntered(with event: NSEvent) {
        onPointerEntered?()
    }

    override func mouseExited(with event: NSEvent) {
        onPointerExited?()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
        onAppearanceChanged?()
    }
}
