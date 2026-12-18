import AppKit
import SwiftTerm

/// Shared styling for the popup, so every control uses the same system
/// fonts, SF Symbols, and dynamic colors in light and dark appearances.
@MainActor enum PopupStyle {
    static func symbol(_ name: String, _ description: String, size: CGFloat = 13,
                       weight: NSFont.Weight = .regular) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: description)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: size, weight: weight))
    }

    static var truncatingParagraph: NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        return style
    }

    /// Toolbar buttons show a bezel only on hover, like Finder and Xcode toolbars.
    static func applyToolbarBezel(_ button: NSButton) {
        if #available(macOS 14.0, *) { button.bezelStyle = .toolbar } else { button.bezelStyle = .texturedRounded }
        button.showsBorderOnlyWhileMouseInside = true
        button.controlSize = .regular
        button.setContentHuggingPriority(.required, for: .horizontal)
    }

    /// Icon-only button. The title is kept for accessibility and automation.
    static func toolbarButton(_ button: NSButton, symbol name: String, tip: String) {
        button.image = symbol(name, tip)
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleNone
        button.toolTip = tip
        applyToolbarBezel(button)
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 28).isActive = true
    }

    static func toolbarToggle(_ button: NSButton, symbol name: String, onSymbol: String, tip: String) {
        button.setButtonType(.toggle)
        toolbarButton(button, symbol: name, tip: tip)
        button.alternateImage = symbol(onSymbol, tip)
        refreshToggle(button)
    }

    /// Small borderless icon used inside history rows.
    static func rowButton(_ button: NSButton, symbol name: String, tip: String) {
        button.image = symbol(name, tip, size: 12)
        button.imagePosition = .imageOnly
        button.isBordered = false
        button.toolTip = tip
        button.contentTintColor = .secondaryLabelColor
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.widthAnchor.constraint(equalToConstant: 24).isActive = true
        button.heightAnchor.constraint(equalToConstant: 20).isActive = true
    }

    static func rowToggle(_ button: NSButton, symbol name: String, onSymbol: String, tip: String) {
        button.setButtonType(.toggle)
        rowButton(button, symbol: name, tip: tip)
        button.alternateImage = symbol(onSymbol, tip, size: 12)
    }

    /// Quiet text action for section headers and the Details bar: plain text
    /// with a bezel only on hover, like "Clear" in Notification Center.
    static func textAction(_ button: NSButton, symbol name: String? = nil, destructive: Bool = false) {
        applyToolbarBezel(button)
        button.controlSize = .small
        button.font = .systemFont(ofSize: NSFont.smallSystemFontSize, weight: .medium)
        if let name {
            button.image = symbol(name, button.title, size: 10, weight: .semibold)
            button.imagePosition = .imageLeading
            button.imageHugsTitle = true
        }
        button.contentTintColor = destructive ? .systemRed : .secondaryLabelColor
    }

    /// Small uppercase-free section title, as in a source list.
    static func sectionHeading(_ text: String) -> NSTextField {
        let heading = NSTextField(labelWithString: text)
        heading.font = .systemFont(ofSize: NSFont.smallSystemFontSize, weight: .semibold)
        heading.textColor = .secondaryLabelColor
        heading.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return heading
    }

    /// Starred and pinned states read at a glance through a tint, as in Mail and Finder.
    static func refreshToggle(_ button: NSButton) {
        let on = button.state == .on
        let onColor: NSColor = button.title == "Star" ? .systemYellow : .systemOrange
        button.contentTintColor = on ? onColor : (button.isBordered ? nil : .secondaryLabelColor)
        if button.title == "Keep idle" {
            button.setAccessibilityValue(on ? "On" : "Off")
        }
    }
}

/// Hosts the live terminal edge to edge. While the terminal is attached it
/// paints the terminal background, so the padding around the text matches it.
@MainActor final class TerminalHostView: NSView {
    static let terminalInsets = NSEdgeInsets(top: 6, left: 10, bottom: 6, right: 4)
    var onAppearanceChange: (() -> Void)?
    private var hostsTerminal: Bool { subviews.contains { $0 is TerminalView && !$0.isHidden } }

    override func draw(_ dirtyRect: NSRect) {
        guard hostsTerminal else { return }
        NSColor.textBackgroundColor.setFill()
        // Apps linked on the macOS 14 SDK or later do not clip views to their
        // bounds, so dirtyRect can reach past them and paint over the toolbar.
        dirtyRect.intersection(bounds).fill()
    }
    override func didAddSubview(_ subview: NSView) { super.didAddSubview(subview); needsDisplay = true }
    override func willRemoveSubview(_ subview: NSView) { super.willRemoveSubview(subview); needsDisplay = true }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
        onAppearanceChange?()
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // A popover can take a different appearance than the app.
        if window != nil { onAppearanceChange?() }
    }
}

/// One archived session: a title line with actions, then secondary lines.
/// Highlights on hover, like rows in a source list.
@MainActor final class HistoryRowView: NSView {
    private var hovering = false { didSet { needsDisplay = true } }
    private var tracking: NSTrackingArea?

    init(lines: [NSView]) {
        super.init(frame: .zero)
        let stack = NSStackView(views: lines)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6)
        ])
        for line in lines { line.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
    }
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }
    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func draw(_ dirtyRect: NSRect) {
        guard hovering else { return }
        NSColor.quaternaryLabelColor.withAlphaComponent(0.12).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
    }
}

/// Inline bar for errors, notices and confirmations, placed between the
/// terminal and the status bar so it never covers terminal content.
@MainActor final class PopupBannerView: NSView {
    enum Style { case info, warning }
    var style: Style { didSet { updateStyle() } }
    private let icon = NSImageView()
    private let row = NSStackView()

    private let rounded: Bool

    /// `rounded` draws a card for use inside a list instead of a full-width bar.
    init(style: Style, rounded: Bool = false) {
        self.style = style
        self.rounded = rounded
        super.init(frame: .zero)
        icon.setContentHuggingPriority(.required, for: .horizontal)
        icon.setAccessibilityElement(false)
        row.spacing = 8
        row.alignment = .centerY
        row.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 10)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        let divider = NSBox()
        divider.boxType = .separator
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.isHidden = rounded
        addSubview(divider)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
            divider.leadingAnchor.constraint(equalTo: leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: trailingAnchor),
            divider.topAnchor.constraint(equalTo: topAnchor)
        ])
        updateStyle()
    }
    required init?(coder: NSCoder) { nil }

    func setContent(_ views: [NSView]) {
        for view in row.arrangedSubviews { row.removeArrangedSubview(view); view.removeFromSuperview() }
        row.addArrangedSubview(icon)
        for view in views { row.addArrangedSubview(view) }
    }

    private func updateStyle() {
        let (name, color): (String, NSColor) = style == .warning
            ? ("exclamationmark.triangle.fill", .systemOrange) : ("info.circle.fill", .secondaryLabelColor)
        icon.image = PopupStyle.symbol(name, style == .warning ? "Warning" : "Information", size: 13)
        icon.contentTintColor = color
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        (style == .warning ? NSColor.systemOrange.withAlphaComponent(0.08)
                           : NSColor.quaternaryLabelColor.withAlphaComponent(0.06)).setFill()
        if rounded { NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8).fill() } else { dirtyRect.intersection(bounds).fill() }
    }
}
