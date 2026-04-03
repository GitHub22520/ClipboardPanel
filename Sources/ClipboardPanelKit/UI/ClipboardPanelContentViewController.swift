import AppKit
import Combine
import Foundation

@MainActor
public final class ClipboardPanelContentViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    public var onConfirmSelection: ((ClipboardItem) -> Void)?
    public var onCancel: (() -> Void)?
    public var onClearAll: (() -> Void)?

    private let historyStore: ClipboardHistoryStore
    private let settingsStore: AppSettingsStore
    private let previewBuilder = ClipboardPreviewBuilder()
    private var cancellables = Set<AnyCancellable>()
    private var filteredItems: [ClipboardItem] = []
    private var previewPopover: NSPopover?
    private var previewHoverWorkItem: DispatchWorkItem?
    private var previewCloseWorkItem: DispatchWorkItem?
    private var previewedItemID: UUID?
    private weak var previewAnchorView: NSView?
    private var isPointerInsidePreview = false

    private let titleLabel = NSTextField(labelWithString: "Clipboard Panel")
    private let subtitleLabel = NSTextField(labelWithString: "回车恢复，Delete 删除，输入即搜索，Esc 关闭")
    private let emptyLabel = NSTextField(labelWithString: "还没有剪切历史")
    private let searchField = PanelSearchField()
    private let scrollView = NSScrollView()
    private let tableView = ClipboardTableView(frame: .zero)
    private let footerSeparator = NSBox()
    private let clearButton = NSButton(title: "全部清除", target: nil, action: nil)

    public init(historyStore: ClipboardHistoryStore, settingsStore: AppSettingsStore) {
        self.historyStore = historyStore
        self.settingsStore = settingsStore
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    public override func loadView() {
        let rootView = AppearanceAwarePanelView(frame: NSRect(x: 0, y: 0, width: 360, height: 420))
        rootView.onAppearanceChanged = { [weak self] in
            self?.refreshAppearance()
        }
        view = rootView
        buildView()
        bind()
    }

    public override func viewDidAppear() {
        super.viewDidAppear()
        focusPreferredRow()
    }

    public override func viewWillDisappear() {
        super.viewWillDisappear()
        closePreview()
    }

    public func prepareForPresentation() {
        refreshAppearance()
        searchField.stringValue = ""
        applyFilter(preservingSelection: nil)
        if filteredItems.isEmpty {
            view.window?.makeFirstResponder(searchField)
        } else {
            focusPreferredRow()
        }
    }

    public func focusPreferredRow() {
        guard !filteredItems.isEmpty else { return }

        tableView.window?.makeFirstResponder(tableView)
        tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        tableView.scrollRowToVisible(0)
    }

    public func reloadData() {
        applyFilter(preservingSelection: selectedItemID())
    }

    public func refreshAppearance() {
        applyAppearance()
        searchField.needsDisplay = true
        clearButton.needsDisplay = true
        footerSeparator.needsDisplay = true
        for row in 0..<tableView.numberOfRows {
            if let cell = tableView.view(atColumn: 0, row: row, makeIfNecessary: false) as? ClipboardItemCellView {
                cell.needsDisplay = true
            }
        }
        tableView.enumerateAvailableRowViews { rowView, _ in
            rowView.needsDisplay = true
        }
        tableView.needsDisplay = true
        scrollView.needsDisplay = true
        view.needsDisplay = true
    }

    public func numberOfRows(in tableView: NSTableView) -> Int {
        filteredItems.count
    }

    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("ClipboardItemCell")
        let item = filteredItems[row]

        let cell = (tableView.makeView(withIdentifier: identifier, owner: self) as? ClipboardItemCellView) ?? {
            let view = ClipboardItemCellView()
            view.identifier = identifier
            return view
        }()

        cell.configure(with: item)
        cell.onHoverChanged = { [weak self, weak cell] isHovering in
            guard let self, let cell else { return }

            if isHovering {
                self.schedulePreview(for: item, anchoredTo: cell)
            } else {
                self.schedulePreviewClose()
            }
        }
        return cell
    }

    public func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        56
    }

    private func buildView() {
        view.wantsLayer = true
        titleLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        subtitleLabel.font = .systemFont(ofSize: 11)

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.placeholderString = "搜索剪切历史"
        searchField.target = self
        searchField.action = #selector(handleSearchChanged)
        searchField.onMoveDown = { [weak self] in
            self?.focusPreferredRow()
        }
        searchField.onCancelSearch = { [weak self] in
            self?.onCancel?()
        }

        emptyLabel.font = .systemFont(ofSize: 13)
        emptyLabel.textColor = .secondaryLabelColor
        emptyLabel.alignment = .center
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false

        footerSeparator.boxType = .separator
        footerSeparator.translatesAutoresizingMaskIntoConstraints = false

        clearButton.translatesAutoresizingMaskIntoConstraints = false
        clearButton.bezelStyle = .rounded
        clearButton.controlSize = .large
        clearButton.font = .systemFont(ofSize: 13, weight: .semibold)
        clearButton.title = "全部清除"
        clearButton.target = self
        clearButton.action = #selector(handleClearAll)

        let headerStack = NSStackView(views: [titleLabel, subtitleLabel])
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.orientation = .vertical
        headerStack.alignment = .leading
        headerStack.spacing = 4

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("ClipboardColumn"))
        column.isEditable = false
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.rowSizeStyle = .default
        tableView.intercellSpacing = NSSize(width: 0, height: 6)
        tableView.backgroundColor = .clear
        tableView.selectionHighlightStyle = .regular
        tableView.focusRingType = .none
        tableView.delegate = self
        tableView.dataSource = self
        tableView.doubleAction = #selector(handleDoubleClick)
        tableView.onConfirm = { [weak self] in self?.confirmSelection() }
        tableView.onCancel = { [weak self] in self?.onCancel?() }
        tableView.onDelete = { [weak self] in self?.deleteSelection() }
        tableView.onFocusSearch = { [weak self] in self?.focusSearchField(prefill: nil) }
        tableView.onTextInput = { [weak self] text in self?.focusSearchField(prefill: text) }

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.documentView = tableView
        scrollView.contentView.postsBoundsChangedNotifications = true

        view.addSubview(headerStack)
        view.addSubview(searchField)
        view.addSubview(scrollView)
        view.addSubview(emptyLabel)
        view.addSubview(footerSeparator)
        view.addSubview(clearButton)

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 14),
            headerStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            headerStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            searchField.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 10),
            searchField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            searchField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),

            scrollView.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 10),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            scrollView.bottomAnchor.constraint(equalTo: footerSeparator.topAnchor, constant: -10),

            emptyLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),

            footerSeparator.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            footerSeparator.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            footerSeparator.bottomAnchor.constraint(equalTo: clearButton.topAnchor, constant: -10),

            clearButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            clearButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            clearButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12),
            clearButton.heightAnchor.constraint(equalToConstant: 34)
        ])

        applyAppearance()
        reloadData()
    }

    private func bind() {
        historyStore.$items
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.applyFilter(preservingSelection: self?.selectedItemID())
            }
            .store(in: &cancellables)

        settingsStore.$showsHoverPreview
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] isEnabled in
                guard let self else { return }
                if !isEnabled {
                    self.closePreview()
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(
            for: NSView.boundsDidChangeNotification,
            object: scrollView.contentView
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in
            self?.closePreview()
        }
        .store(in: &cancellables)
    }

    private func updateEmptyState() {
        let isEmpty = filteredItems.isEmpty
        emptyLabel.isHidden = !isEmpty
        scrollView.isHidden = isEmpty

        if searchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            emptyLabel.stringValue = "还没有剪切历史"
        } else {
            emptyLabel.stringValue = "没有匹配的结果"
        }

        clearButton.isEnabled = !historyStore.items.isEmpty

        if !isEmpty, tableView.selectedRow == -1 {
            focusPreferredRow()
        }
    }

    @objc private func handleDoubleClick() {
        closePreview()
        confirmSelection()
    }

    private func confirmSelection() {
        let row = tableView.selectedRow >= 0 ? tableView.selectedRow : 0
        guard filteredItems.indices.contains(row) else { return }
        let item = filteredItems[row]
        onConfirmSelection?(item)
    }

    @objc private func handleSearchChanged() {
        closePreview()
        applyFilter(preservingSelection: selectedItemID())
    }

    @objc private func handleClearAll() {
        closePreview()
        onClearAll?()
    }

    private func applyFilter(preservingSelection itemID: UUID?) {
        filteredItems = ClipboardItemSearch.filter(historyStore.items, query: searchField.stringValue)
        tableView.reloadData()
        restoreSelection(preferredID: itemID)
        updateEmptyState()
    }

    private func restoreSelection(preferredID itemID: UUID?) {
        if let itemID, let index = filteredItems.firstIndex(where: { $0.id == itemID }) {
            tableView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
            tableView.scrollRowToVisible(index)
            return
        }

        if filteredItems.isEmpty {
            tableView.deselectAll(nil)
            return
        }

        tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        tableView.scrollRowToVisible(0)
    }

    private func selectedItemID() -> UUID? {
        guard filteredItems.indices.contains(tableView.selectedRow) else { return nil }
        return filteredItems[tableView.selectedRow].id
    }

    private func deleteSelection() {
        guard filteredItems.indices.contains(tableView.selectedRow) else {
            NSSound.beep()
            return
        }

        let item = filteredItems[tableView.selectedRow]
        closePreview()
        historyStore.remove(id: item.id)
    }

    private func focusSearchField(prefill text: String?) {
        closePreview()
        if let text, !text.isEmpty {
            searchField.stringValue += text
            applyFilter(preservingSelection: nil)
        }

        view.window?.makeFirstResponder(searchField)
    }

    private func schedulePreview(for item: ClipboardItem, anchoredTo view: NSView) {
        guard settingsStore.showsHoverPreview else { return }

        previewHoverWorkItem?.cancel()
        previewCloseWorkItem?.cancel()

        if previewedItemID == item.id, previewPopover?.isShown == true {
            previewAnchorView = view
            return
        }

        let workItem = DispatchWorkItem { [weak self, weak view] in
            guard let self, let view else { return }
            self.showPreview(for: item, anchoredTo: view)
        }

        previewHoverWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: workItem)
    }

    private func schedulePreviewClose() {
        previewHoverWorkItem?.cancel()
        previewCloseWorkItem?.cancel()

        let workItem = DispatchWorkItem { [weak self] in
            guard let self, !self.isPointerInsidePreview else { return }
            self.closePreview()
        }

        previewCloseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: workItem)
    }

    private func showPreview(for item: ClipboardItem, anchoredTo view: NSView) {
        guard settingsStore.showsHoverPreview else { return }

        previewCloseWorkItem?.cancel()
        isPointerInsidePreview = false

        let content = previewBuilder.makePreviewContent(for: item)
        let previewController = ClipboardPreviewViewController(item: item, content: content)
        previewController.onPointerEntered = { [weak self] in
            self?.previewCloseWorkItem?.cancel()
            self?.isPointerInsidePreview = true
        }
        previewController.onPointerExited = { [weak self] in
            self?.isPointerInsidePreview = false
            self?.schedulePreviewClose()
        }

        let popover = previewPopover ?? {
            let popover = NSPopover()
            popover.animates = true
            popover.behavior = .applicationDefined
            self.previewPopover = popover
            return popover
        }()

        popover.contentViewController = previewController

        if popover.isShown {
            popover.performClose(nil)
        }

        popover.show(relativeTo: view.bounds, of: view, preferredEdge: .maxX)
        previewedItemID = item.id
        previewAnchorView = view
    }

    private func closePreview() {
        previewHoverWorkItem?.cancel()
        previewCloseWorkItem?.cancel()
        previewPopover?.performClose(nil)
        previewedItemID = nil
        previewAnchorView = nil
        isPointerInsidePreview = false
    }

    private func applyAppearance() {
        titleLabel.textColor = .labelColor
        subtitleLabel.textColor = .secondaryLabelColor
        emptyLabel.textColor = .secondaryLabelColor
        clearButton.contentTintColor = .labelColor
    }
}

@MainActor
private final class AppearanceAwarePanelView: NSView {
    var onAppearanceChanged: (() -> Void)?

    override var wantsUpdateLayer: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        needsDisplay = true
    }

    override func updateLayer() {
        guard let layer else { return }
        var backgroundColor = NSColor.windowBackgroundColor.cgColor
        effectiveAppearance.performAsCurrentDrawingAppearance {
            backgroundColor = NSColor.windowBackgroundColor.cgColor
        }
        layer.backgroundColor = backgroundColor
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
        onAppearanceChanged?()
    }
}

@MainActor
private final class ClipboardTableView: NSTableView {
    var onConfirm: (() -> Void)?
    var onCancel: (() -> Void)?
    var onDelete: (() -> Void)?
    var onFocusSearch: (() -> Void)?
    var onTextInput: ((String) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers?.lowercased() == "f" {
            onFocusSearch?()
            return
        }

        switch event.keyCode {
        case 36, 76:
            onConfirm?()
        case 53:
            onCancel?()
        case 51, 117:
            onDelete?()
        default:
            if shouldRouteToSearch(event: event),
               let characters = event.characters,
               !characters.isEmpty {
                onTextInput?(characters)
                return
            }

            super.keyDown(with: event)
        }
    }

    private func shouldRouteToSearch(event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard modifiers.isSubset(of: [.shift]) else { return false }

        guard let characters = event.charactersIgnoringModifiers else { return false }
        return characters.rangeOfCharacter(from: .alphanumerics) != nil
    }
}

@MainActor
private final class PanelSearchField: NSSearchField {
    var onMoveDown: (() -> Void)?
    var onCancelSearch: (() -> Void)?

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 125:
            onMoveDown?()
        case 53:
            onCancelSearch?()
        default:
            super.keyDown(with: event)
        }
    }
}
