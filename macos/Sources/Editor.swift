import AppKit

final class BlockEditor: NSPanel {
    override var canBecomeKey: Bool { true }
    private let input = NSTextView()
    private let hint = NSTextField(labelWithString: "Enter to save · Shift+Enter for a new line · Esc to cancel")
    var commit: ((String) throws -> Void)?
    var finished: (() -> Void)?

    init(index: Int, text: String, anchor: CGPoint) {
        let size = CGSize(width: 468, height: 268)
        super.init(contentRect: CGRect(origin: .zero, size: size), styleMask: [.titled, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        title = "SuperCopy · Edit block \(index + 1)"
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        setFrame(Placement.near(anchor, size: frame.size, within: ScreenGeometry.area(near: anchor)), display: false)
        let scroll = NSScrollView(frame: CGRect(x: 14, y: 82, width: 440, height: 172))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        input.frame = CGRect(origin: .zero, size: scroll.contentSize)
        input.isRichText = false
        input.isAutomaticQuoteSubstitutionEnabled = false
        input.isAutomaticDashSubstitutionEnabled = false
        input.isAutomaticTextReplacementEnabled = false
        input.isAutomaticSpellingCorrectionEnabled = false
        input.allowsUndo = true
        input.font = .systemFont(ofSize: 14)
        input.textContainerInset = NSSize(width: 6, height: 6)
        input.isVerticallyResizable = true
        input.isHorizontallyResizable = false
        input.autoresizingMask = [.width]
        input.textContainer?.widthTracksTextView = true
        input.string = text
        scroll.documentView = input
        contentView?.addSubview(scroll)
        hint.font = .systemFont(ofSize: 12)
        hint.frame = CGRect(x: 16, y: 54, width: 440, height: 20)
        contentView?.addSubview(hint)
        for (label, action, x) in [("Cancel", #selector(cancelEdit), 267), ("Save", #selector(saveEdit), 360)] {
            let button = NSButton(title: label, target: self, action: action)
            button.frame = CGRect(x: x, y: 12, width: 94, height: 32)
            contentView?.addSubview(button)
        }
        initialFirstResponder = input
    }
    func present() {
        makeKeyAndOrderFront(nil)
        makeFirstResponder(input)
        input.selectAll(nil)
    }
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, !input.hasMarkedText() {
            switch event.keyCode {
            case 53: cancelEdit(); return
            case 36, 76:
                if event.modifierFlags.contains(.shift) { input.insertNewline(nil) }
                else { saveEdit() }
                return
            default: break
            }
        }
        super.sendEvent(event)
    }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command {
            switch event.charactersIgnoringModifiers {
            case "a": input.selectAll(nil)
            case "c": input.copy(nil)
            case "x": input.cut(nil)
            case "v": input.pasteAsPlainText(nil)
            case "z": input.undoManager?.undo()
            case "w": cancelEdit()
            default: return super.performKeyEquivalent(with: event)
            }
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
    @objc private func saveEdit() {
        do { try commit?(input.string); cancelEdit() }
        catch {
            hint.stringValue = "Enter nonblank text. Total limit: 2,000,000 characters."
            hint.textColor = .systemRed
            makeFirstResponder(input)
        }
    }
    @objc private func cancelEdit() {
        orderOut(nil)
        finished?()
    }
}
