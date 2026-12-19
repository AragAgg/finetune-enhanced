// FineTune/TouchBar/TouchBarController.swift
import AppKit
import Observation

private extension NSTouchBarItem.Identifier {
    static let fineTuneTray = NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.tray")
    static let fineTuneStatus = NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.status")
    static let fineTuneEQPreset = NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.eqPreset")
    static let fineTuneLeadingSpace = NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.leadingSpace")
    static let fineTuneTrailingSpace = NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.trailingSpace")
    static let fineTuneEQPresets = NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.eqPresets")
}

/// One preset name in the EQ preset list. The applied preset sits in a pill, the way the system marks
/// the current choice in its own Touch Bar pickers. Drawn here because the scrubber's built-in
/// selection background does not render in a system-presented bar.
private final class PresetItemView: NSScrubberItemView {
    static let font = NSFont.systemFont(ofSize: 15)
    static let horizontalPadding: CGFloat = 14

    private let label = NSTextField(labelWithString: "")
    private let pill = NSView()

    var title: String {
        get { label.stringValue }
        set { label.stringValue = newValue }
    }

    var isApplied = false {
        didSet {
            pill.isHidden = !isApplied
            label.textColor = isApplied ? .white : .secondaryLabelColor
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        pill.wantsLayer = true
        pill.layer?.cornerRadius = 6
        pill.layer?.backgroundColor = NSColor(white: 1, alpha: 0.2).cgColor
        pill.isHidden = true
        pill.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pill)

        label.font = Self.font
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        NSLayoutConstraint.activate([
            pill.leadingAnchor.constraint(equalTo: leadingAnchor),
            pill.trailingAnchor.constraint(equalTo: trailingAnchor),
            pill.topAnchor.constraint(equalTo: topAnchor),
            pill.bottomAnchor.constraint(equalTo: bottomAnchor),
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}

/// The reverb parameters the panel exposes. One of them is shown as a full slider at a time; the
/// others collapse to their icon and expand in its place when touched.
private enum ReverbParameter: Int, CaseIterable {
    case mix
    case roomSize
    case width

    var title: String {
        switch self {
        case .mix: return "Reverb"
        case .roomSize: return "Room Size"
        case .width: return "Width"
        }
    }

    var image: NSImage {
        let symbolName: String
        switch self {
        case .mix: symbolName = "dot.radiowaves.left.and.right"
        case .roomSize: symbolName = "cube"
        case .width: symbolName = "arrow.left.and.right"
        }
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: title)
            ?? NSImage(named: NSImage.touchBarAudioOutputVolumeHighTemplateName)!
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        return image.withSymbolConfiguration(configuration) ?? image
    }

    /// Fill colour of the slider's track, so the three are told apart at a glance.
    var color: NSColor {
        switch self {
        case .mix: return .systemBlue
        case .roomSize: return .systemPurple
        case .width: return .systemPink
        }
    }

    var identifier: NSTouchBarItem.Identifier {
        NSTouchBarItem.Identifier("com.finetuneapp.FineTune.touchbar.parameter.\(rawValue)")
    }
}

/// A reverb parameter in the panel: an icon button that is also a slider. Touching it and
/// dragging changes the value straight away, without lifting the finger, the way the Control
/// Strip's volume and brightness buttons do. The expanded one shows its track and knob.
///
/// It is drawn here rather than built from NSButton and NSSliderTouchBarItem because the drag has
/// to keep tracking while the control expands, which swapping one view for another cannot do.
private final class ParameterSliderView: NSView {
    static let collapsedWidth: CGFloat = 72
    private static let iconInset: CGFloat = 14
    private static let knobSize = NSSize(width: 30, height: 30)

    let parameter: ReverbParameter
    var onTouchDown: (() -> Void)?
    var onTouchUp: (() -> Void)?
    var onChange: ((Double) -> Void)?

    var value: Double = 0 {
        didSet {
            if value != oldValue {
                needsDisplay = true
                setAccessibilityValue("\(Int((value * 100).rounded()))%")
            }
        }
    }

    var isExpanded = false {
        didSet {
            guard isExpanded != oldValue else { return }
            invalidateIntrinsicContentSize()
            needsLayout = true
            needsDisplay = true
        }
    }

    /// Width when expanded. An intrinsic size, because the Touch Bar only re-measures an item
    /// when its view's intrinsic size is invalidated, and drops an item that no longer fits.
    var expandedWidth: CGFloat = 200 {
        didSet {
            if expandedWidth != oldValue, isExpanded { invalidateIntrinsicContentSize() }
        }
    }

    private(set) var isTracking = false
    private var trackingTouch: NSTouch?
    private var touchStartX: CGFloat = 0
    private var valueAtTouchStart: Double = 0
    private let iconView: NSImageView

    init(parameter: ReverbParameter) {
        self.parameter = parameter
        iconView = NSImageView(image: parameter.image)
        super.init(frame: .zero)
        iconView.contentTintColor = .white
        addSubview(iconView)
        allowedTouchTypes = .direct
        setAccessibilityElement(true)
        setAccessibilityRole(.slider)
        setAccessibilityLabel(parameter.title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: isExpanded ? expandedWidth : Self.collapsedWidth, height: 30)
    }

    override func layout() {
        super.layout()
        let size = iconView.fittingSize
        let x = isExpanded ? Self.iconInset : (bounds.width - size.width) / 2
        iconView.frame = NSRect(x: x, y: (bounds.height - size.height) / 2, width: size.width, height: size.height)
    }

    /// The span the knob's centre travels over, for a control of the given width.
    private func knobTravel(forWidth width: CGFloat) -> ClosedRange<CGFloat> {
        let start = Self.iconInset + iconView.fittingSize.width + 12 + Self.knobSize.width / 2
        let end = width - Self.knobSize.width / 2
        return start...max(start + 1, end)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 1, alpha: 0.2).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
        guard isExpanded else { return }

        let travel = knobTravel(forWidth: bounds.width)
        let knobX = travel.lowerBound + (travel.upperBound - travel.lowerBound) * CGFloat(value)
        let trackRect = NSRect(
            x: travel.lowerBound - Self.knobSize.width / 2,
            y: bounds.midY - 2,
            width: travel.upperBound - travel.lowerBound + Self.knobSize.width - 12,
            height: 4
        )
        NSColor(white: 1, alpha: 0.3).setFill()
        NSBezierPath(roundedRect: trackRect, xRadius: 2, yRadius: 2).fill()

        var filledRect = trackRect
        filledRect.size.width = max(0, knobX - trackRect.minX)
        parameter.color.setFill()
        NSBezierPath(roundedRect: filledRect, xRadius: 2, yRadius: 2).fill()

        let knobRect = NSRect(
            x: knobX - Self.knobSize.width / 2,
            y: bounds.midY - Self.knobSize.height / 2,
            width: Self.knobSize.width,
            height: Self.knobSize.height
        )
        NSColor.white.setFill()
        NSBezierPath(roundedRect: knobRect, xRadius: 6, yRadius: 6).fill()
    }

    // MARK: Touch tracking

    override func touchesBegan(with event: NSEvent) {
        guard trackingTouch == nil, let touch = event.touches(matching: .began, in: self).first else { return }
        trackingTouch = touch
        isTracking = true
        // Window coordinates: this view moves and grows as it expands under the finger.
        touchStartX = touch.location(in: nil).x
        valueAtTouchStart = value
        onTouchDown?()
    }

    override func touchesMoved(with event: NSEvent) {
        guard let touch = currentTouch(in: event, phase: .moved) else { return }
        let travel = knobTravel(forWidth: expandedWidth)
        let delta = Double((touch.location(in: nil).x - touchStartX) / (travel.upperBound - travel.lowerBound))
        let newValue = min(1, max(0, valueAtTouchStart + delta))
        guard newValue != value else { return }
        value = newValue
        onChange?(newValue)
    }

    override func touchesEnded(with event: NSEvent) {
        if currentTouch(in: event, phase: .ended) != nil { endTracking() }
    }

    override func touchesCancelled(with event: NSEvent) {
        if currentTouch(in: event, phase: .cancelled) != nil { endTracking() }
    }

    private func currentTouch(in event: NSEvent, phase: NSTouch.Phase) -> NSTouch? {
        guard let trackingTouch else { return nil }
        return event.touches(matching: phase, in: self).first { $0.identity.isEqual(trackingTouch.identity) }
    }

    private func endTracking() {
        trackingTouch = nil
        isTracking = false
        onTouchUp?()
    }
}

/// Empty space beside the controls of a Command-summoned panel. Touching it dismisses the panel.
private final class DismissAreaView: NSView {
    var onTouch: (() -> Void)?

    /// An intrinsic size for the same reason as `ParameterSliderView.expandedWidth`.
    var preferredWidth: CGFloat = 0 {
        didSet {
            if preferredWidth != oldValue { invalidateIntrinsicContentSize() }
        }
    }

    init() {
        super.init(frame: .zero)
        allowedTouchTypes = .direct
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: preferredWidth, height: 30)
    }

    override func touchesBegan(with event: NSEvent) {
        onTouch?()
    }
}

/// Keeps a FineTune button in the Touch Bar's Control Strip and, when tapped, shows a panel with
/// the EQ preset and the reverb sliders. The panel stays up while other apps are frontmost, until
/// the user closes it.
///
/// The panel has no notion of a selected app. Whatever is changed applies to every app that is
/// currently playing audio, and the panel shows the state of the frontmost one of them.
///
/// The preset list is a second page of the same panel rather than an `NSPopoverTouchBarItem`,
/// because popovers do not open from a system-presented Touch Bar. Picking a preset, or tapping
/// the panel's close box, returns from it to the sliders.
@MainActor
final class TouchBarController: NSObject {
    private static let panelVisibleKey = "FineTuneTouchBarPanelVisible"
    private static let presetItemIdentifier = NSUserInterfaceItemIdentifier("preset")

    /// Width available to the panel's items next to the collapsed Control Strip, measured on the
    /// narrowest Touch Bar (the models with a physical Esc key).
    private static let panelWidth: CGFloat = 618
    /// The same, for a Command-summoned panel, which replaces the Control Strip.
    private static let fullPanelWidth: CGFloat = 996
    /// Width of the expanded slider in a Command-summoned panel; the rest is left empty.
    private static let focusedSliderWidth: CGFloat = 360
    private static let itemSpacing: CGFloat = 8
    /// The Touch Bar never lays a button out narrower than this, whatever its fitting size.
    private static let minimumButtonWidth: CGFloat = 72

    /// How long Command must be held on its own before the panel appears, so ordinary shortcuts
    /// such as Command-C do not flash it.
    private static let commandHoldDelay: TimeInterval = 0.15
    /// How long a panel summoned with Command stays after Command is released and the last touch.
    private static let autoHideDelay: TimeInterval = 1.5

    private let audioEngine: AudioEngine
    private let defaults: UserDefaults
    private let currentModifierFlags: () -> NSEvent.ModifierFlags
    private let secondsSinceLastKeyDown: () -> TimeInterval

    private var isStarted = false
    private var isTerminating = false
    private var refreshScheduled = false
    private var visibilityObservation: NSKeyValueObservation?
    private var slotTimer: Timer?

    // Summoning the panel by holding Command.
    private var modifierTimer: DispatchSourceTimer?
    private var modifierMonitors: [Any] = []
    private var latencyActivity: NSObjectProtocol?
    private var commandHeldSince: Date?
    /// True when the current hold must not summon the panel (again): a key was typed, so Command
    /// is being used for a shortcut, or the panel was already dismissed during this hold.
    private var commandHoldIsSpent = false
    /// True while the panel is up because Command was held, rather than opened from the Control
    /// Strip. Such a panel hides itself again and is not remembered as the user's choice.
    private var isAutoShown = false
    private var autoHideDeadline: Date?

    private var isShowingPresets = false
    private var expandedParameter = ReverbParameter.mix

    /// Apps currently playing audio; every change is applied to all of them.
    private var targets: [AudioApp] = []
    private var eqSettings = EQSettings.flat
    private var reverbSettings = ReverbSettings.default

    // MARK: Touch Bar items

    private let trayItem = NSCustomTouchBarItem(identifier: .fineTuneTray)
    private let panel = NSTouchBar()
    private let statusItem = NSCustomTouchBarItem(identifier: .fineTuneStatus)
    private let eqPresetItem = NSCustomTouchBarItem(identifier: .fineTuneEQPreset)
    private let eqPresetButton = NSButton(title: "", target: nil, action: nil)
    private let eqPresetsItem = NSCustomTouchBarItem(identifier: .fineTuneEQPresets)
    private let eqScrubber = NSScrubber()
    private var parameterViews: [ReverbParameter: ParameterSliderView] = [:]
    private let leadingSpace = DismissAreaView()
    private let trailingSpace = DismissAreaView()

    private let eqPresets = EQPreset.allCases

    init(
        audioEngine: AudioEngine,
        defaults: UserDefaults = .standard,
        currentModifierFlags: @escaping () -> NSEvent.ModifierFlags = { NSEvent.modifierFlags },
        secondsSinceLastKeyDown: @escaping () -> TimeInterval = {
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        }
    ) {
        self.audioEngine = audioEngine
        self.defaults = defaults
        self.currentModifierFlags = currentModifierFlags
        self.secondsSinceLastKeyDown = secondsSinceLastKeyDown
        super.init()
    }

    // MARK: - Lifecycle

    /// Adds the Control Strip button. Does nothing on Macs without a Touch Bar.
    func start() {
        guard !isStarted, SystemTouchBar.isAvailable else { return }
        isStarted = true

        buildItems()
        refresh()

        SystemTouchBar.addToControlStrip(trayItem)

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(frontmostAppChanged(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillTerminate(_:)),
            name: NSApplication.willTerminateNotification,
            object: nil
        )

        // The panel can be closed from its own close box, so remember what the user last chose.
        visibilityObservation = panel.observe(\.isVisible, options: [.new]) { [weak self] _, _ in
            // Read the state when the hop lands rather than carrying the observed value across
            // it: a quick hide-and-show would otherwise be handled as stale, out-of-date steps.
            Task { @MainActor in
                guard let self else { return }
                self.panelVisibilityChanged(self.panel.isVisible)
            }
        }

        if defaults.object(forKey: Self.panelVisibleKey) as? Bool ?? true {
            SystemTouchBar.present(panel, from: trayItem)
        }

        // The Control Strip has one slot for third-party items, and the system's Now Playing
        // button takes it whenever media starts. Nothing announces that, so keep claiming it.
        let timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.reclaimControlStripSlot() }
        }
        timer.tolerance = 0.5
        slotTimer = timer

        // Polled rather than only observed: watching the keyboard in other apps can need an
        // accessibility permission, while reading the current modifier state never does.
        //
        // macOS throttles the timers of an app with no windows on screen, which turned a short
        // hold into a wait of more than a second. The activity and the strict timer opt out.
        latencyActivity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep, .latencyCritical],
            reason: "Showing the Touch Bar panel as soon as Command is held"
        )
        let modifierTimer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
        modifierTimer.schedule(deadline: .now(), repeating: .milliseconds(50), leeway: .milliseconds(5))
        modifierTimer.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.pollCommandKey() }
        }
        modifierTimer.resume()
        self.modifierTimer = modifierTimer

        // Where the system does deliver modifier changes, react to them at once as well.
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged, handler: { [weak self] _ in
            Task { @MainActor in self?.pollCommandKey() }
        }) {
            modifierMonitors.append(monitor)
        }
    }

    /// Shows the panel while Command is held on its own, and hides it again a moment after
    /// Command is released and the panel was last touched.
    private func pollCommandKey() {
        guard isStarted else { return }
        let now = Date()
        let flags = currentModifierFlags().intersection([.command, .shift, .option, .control])

        if flags == .command {
            autoHideDeadline = nil
            let heldSince = commandHeldSince ?? now
            commandHeldSince = heldSince
            let heldFor = now.timeIntervalSince(heldSince)
            if secondsSinceLastKeyDown() < heldFor {
                commandHoldIsSpent = true
            }
            if commandHoldIsSpent {
                // A slow shortcut can outlast the hold delay; take the panel away again.
                if !parameterViews.values.contains(where: \.isTracking) {
                    dismissAutoShownPanel()
                }
                return
            }
            if !panel.isVisible, heldFor >= Self.commandHoldDelay {
                isAutoShown = true
                isShowingPresets = false
                updateControls()
                SystemTouchBar.present(panel, from: trayItem, fullWidth: true, animated: false)
            }
            return
        }

        commandHeldSince = nil
        commandHoldIsSpent = false
        guard isAutoShown, panel.isVisible else { return }
        if parameterViews.values.contains(where: \.isTracking) {
            autoHideDeadline = now.addingTimeInterval(Self.autoHideDelay)
        } else if let deadline = autoHideDeadline {
            if now >= deadline {
                dismissAutoShownPanel()
            }
        } else {
            autoHideDeadline = now.addingTimeInterval(Self.autoHideDelay)
        }
    }

    private func dismissAutoShownPanel() {
        guard isAutoShown, panel.isVisible else { return }
        autoHideDeadline = nil
        isShowingPresets = false
        // Still holding Command must not bring it straight back.
        commandHoldIsSpent = commandHeldSince != nil
        SystemTouchBar.dismiss(panel)
    }

    /// Any touch on a Command-summoned panel restarts its countdown to hiding.
    private func noteInteraction() {
        if isAutoShown, autoHideDeadline != nil {
            autoHideDeadline = Date().addingTimeInterval(Self.autoHideDelay)
        }
    }

    private func reclaimControlStripSlot() {
        guard isStarted, !panel.isVisible else { return }
        SystemTouchBar.reclaimControlStripSlot(for: trayItem)
    }

    func stop() {
        guard isStarted else { return }
        isStarted = false
        isTerminating = true
        visibilityObservation = nil
        slotTimer?.invalidate()
        slotTimer = nil
        modifierTimer?.cancel()
        modifierTimer = nil
        modifierMonitors.forEach(NSEvent.removeMonitor)
        modifierMonitors.removeAll()
        if let latencyActivity {
            ProcessInfo.processInfo.endActivity(latencyActivity)
            self.latencyActivity = nil
        }
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
        SystemTouchBar.dismiss(panel)
        SystemTouchBar.removeFromControlStrip(trayItem)
    }

    @objc private func appWillTerminate(_ notification: Notification) {
        stop()
    }

    private func panelVisibilityChanged(_ isVisible: Bool) {
        // Quitting also hides the panel; that must not count as the user closing it.
        guard !isTerminating else { return }
        // The preset list has no back button of its own: the panel's close box leaves the list
        // and returns to the sliders instead of closing the panel.
        if !isVisible, isShowingPresets {
            isShowingPresets = false
            updateControls()
            // Presenting while the system is still collapsing the panel leaves the bar in a
            // broken state, so wait for the collapse to finish.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self, self.isStarted, !self.panel.isVisible else { return }
                SystemTouchBar.present(self.panel, from: self.trayItem, fullWidth: self.isAutoShown, animated: !self.isAutoShown)
            }
            return
        }
        // A panel summoned with Command comes and goes by itself; only what the user chose from
        // the Control Strip or the close box is remembered.
        if isAutoShown {
            if !isVisible {
                isAutoShown = false
                autoHideDeadline = nil
            }
            return
        }
        defaults.set(isVisible, forKey: Self.panelVisibleKey)
    }

    // MARK: - Building

    private func buildItems() {
        let trayImage = NSImage(systemSymbolName: "dial.medium", accessibilityDescription: "FineTune")
            ?? NSImage(named: NSImage.touchBarAudioOutputVolumeHighTemplateName)!
        let trayButton = NSButton(image: trayImage, target: self, action: #selector(togglePanel(_:)))
        trayButton.setAccessibilityLabel("FineTune")
        trayItem.view = trayButton

        let status = NSTextField(labelWithString: "Nothing is playing")
        status.textColor = .secondaryLabelColor
        statusItem.view = status

        eqPresetButton.target = self
        eqPresetButton.action = #selector(showPresets(_:))
        eqPresetButton.setAccessibilityLabel("Equalizer preset")
        eqPresetItem.view = eqPresetButton

        eqScrubber.register(PresetItemView.self, forItemIdentifier: Self.presetItemIdentifier)
        eqScrubber.mode = .free
        eqScrubber.dataSource = self
        eqScrubber.delegate = self
        let layout = NSScrubberFlowLayout()
        layout.itemSpacing = 2
        eqScrubber.scrubberLayout = layout
        eqScrubber.setAccessibilityLabel("Equalizer preset")
        eqPresetsItem.view = eqScrubber

        var items: Set<NSTouchBarItem> = [statusItem, eqPresetItem, eqPresetsItem]
        for (identifier, view) in [(NSTouchBarItem.Identifier.fineTuneLeadingSpace, leadingSpace), (.fineTuneTrailingSpace, trailingSpace)] {
            view.onTouch = { [weak self] in self?.dismissAutoShownPanel() }
            let item = NSCustomTouchBarItem(identifier: identifier)
            item.view = view
            items.insert(item)
        }
        for parameter in ReverbParameter.allCases {
            let view = ParameterSliderView(parameter: parameter)
            view.onTouchDown = { [weak self] in
                self?.expand(parameter)
                self?.setFocus(on: parameter)
            }
            view.onTouchUp = { [weak self] in self?.setFocus(on: nil) }
            view.onChange = { [weak self] value in self?.setValue(value, of: parameter) }
            parameterViews[parameter] = view
            let item = NSCustomTouchBarItem(identifier: parameter.identifier)
            item.view = view
            item.customizationLabel = parameter.title
            items.insert(item)
        }
        panel.templateItems = items
    }

    // MARK: - State

    /// Re-reads everything the panel shows and re-arms observation, so changes made in the menu
    /// bar popup (or apps starting and stopping audio) show up here too.
    private func refresh() {
        refreshScheduled = false
        withObservationTracking {
            targets = audioEngine.apps
                .filter { !audioEngine.settingsManager.isIgnored($0.persistenceIdentifier) }
            if let shown = shownApp() {
                eqSettings = audioEngine.getEQSettings(for: shown)
                reverbSettings = audioEngine.getReverbSettings(for: shown)
            }
        } onChange: { [weak self] in
            Task { @MainActor in self?.scheduleRefresh() }
        }
        updateControls()
        // An app starting to play is exactly when Now Playing takes the slot.
        reclaimControlStripSlot()
    }

    private func scheduleRefresh() {
        guard isStarted, !refreshScheduled else { return }
        refreshScheduled = true
        DispatchQueue.main.async { [weak self] in self?.refresh() }
    }

    /// The app whose settings the panel displays: the frontmost app if it is playing, otherwise
    /// the first app that is.
    private func shownApp() -> AudioApp? {
        if let frontmost = NSWorkspace.shared.frontmostApplication {
            let match = targets.first { app in
                app.id == frontmost.processIdentifier
                    || (app.bundleID != nil && app.bundleID == frontmost.bundleIdentifier)
            }
            if let match { return match }
        }
        return targets.first
    }

    private var appliedPresetIndex: Int? {
        guard eqSettings.isEnabled else { return nil }
        return eqPresets.firstIndex { $0.settings.bandGains == eqSettings.bandGains }
    }

    private func value(of parameter: ReverbParameter) -> Double {
        switch parameter {
        case .mix: return reverbSettings.isEnabled ? Double(reverbSettings.clampedWetDryMix) : 0
        case .roomSize: return Double(reverbSettings.clampedRoomSize)
        case .width: return Double(reverbSettings.clampedWidth)
        }
    }

    private func updateControls() {
        let identifiers: [NSTouchBarItem.Identifier]
        if targets.isEmpty {
            isShowingPresets = false
            identifiers = isAutoShown
                ? [.fineTuneLeadingSpace, .fineTuneStatus, .fineTuneTrailingSpace]
                : [.fineTuneStatus]
        } else if isShowingPresets {
            identifiers = [.fineTuneEQPresets]
        } else if isAutoShown {
            // Centred, with empty space either side that dismisses the panel when touched.
            identifiers = [.fineTuneLeadingSpace, .fineTuneEQPreset]
                + ReverbParameter.allCases.map(\.identifier)
                + [.fineTuneTrailingSpace]
        } else {
            identifiers = [.fineTuneEQPreset] + ReverbParameter.allCases.map(\.identifier)
        }
        if panel.defaultItemIdentifiers != identifiers {
            panel.defaultItemIdentifiers = identifiers
        }
        guard !targets.isEmpty else {
            let space = ((Self.fullPanelWidth - 240) / 2).rounded(.down)
            leadingSpace.preferredWidth = space
            trailingSpace.preferredWidth = space
            return
        }

        let applied = appliedPresetIndex
        let title = eqSettings.isEnabled ? (applied.map { eqPresets[$0].name } ?? "Custom") : "EQ Off"
        if eqPresetButton.title != title {
            eqPresetButton.title = title
        }

        // Only touch the scrubber when the selection really differs, so a refresh that arrives
        // mid-scroll does not yank the list around.
        if eqScrubber.selectedIndex != applied ?? -1 {
            eqScrubber.selectedIndex = applied ?? -1
        }
        for index in 0..<eqScrubber.numberOfItems {
            (eqScrubber.itemViewForItem(at: index) as? PresetItemView)?.isApplied = index == applied
        }

        // The Touch Bar drops any item that does not fit instead of shrinking it, so the widths
        // are worked out here to add up to exactly the room there is.
        let presetWidth = max(eqPresetButton.fittingSize.width, Self.minimumButtonWidth)
        let collapsedWidth = CGFloat(ReverbParameter.allCases.count - 1) * ParameterSliderView.collapsedWidth
        let expandedWidth: CGFloat
        if isAutoShown {
            // Preset button, three sliders and two spaces: five gaps between six items.
            let free = Self.fullPanelWidth - presetWidth - collapsedWidth - Self.itemSpacing * 5
            expandedWidth = min(Self.focusedSliderWidth, free - 2 * Self.minimumButtonWidth)
            let space = ((free - expandedWidth) / 2).rounded(.down)
            leadingSpace.preferredWidth = space
            trailingSpace.preferredWidth = space
        } else {
            expandedWidth = Self.panelWidth - presetWidth - collapsedWidth
                - Self.itemSpacing * CGFloat(ReverbParameter.allCases.count)
        }
        for (parameter, view) in parameterViews {
            view.expandedWidth = max(120, expandedWidth.rounded(.down))
            view.isExpanded = parameter == expandedParameter
            // A drag owns the value while it lasts; echoing settings back would fight the finger.
            if !view.isTracking {
                view.value = value(of: parameter)
            }
        }
    }

    // MARK: - Actions

    @objc private func togglePanel(_ sender: Any?) {
        if panel.isVisible {
            isShowingPresets = false
            SystemTouchBar.minimize(panel)
        } else {
            isShowingPresets = false
            updateControls()
            SystemTouchBar.present(panel, from: trayItem)
        }
    }

    @objc private func frontmostAppChanged(_ notification: Notification) {
        refresh()
    }

    /// Opens the preset list scrolled to the preset that is currently applied.
    @objc private func showPresets(_ sender: Any?) {
        noteInteraction()
        isShowingPresets = true
        updateControls()
        if let applied = appliedPresetIndex {
            eqScrubber.scrollItem(at: applied, to: .center)
        }
    }

    private func expand(_ parameter: ReverbParameter) {
        noteInteraction()
        guard expandedParameter != parameter else { return }
        expandedParameter = parameter
        updateControls()
    }

    /// While a slider is held, everything else in the panel fades out, so the bar reads as that
    /// one slider, like the system's volume and brightness controls. The other items keep their
    /// place rather than being removed, so nothing moves under the finger.
    private func setFocus(on focused: ReverbParameter?) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            eqPresetButton.animator().alphaValue = focused == nil ? 1 : 0
            for (parameter, view) in parameterViews {
                view.animator().alphaValue = focused == nil || parameter == focused ? 1 : 0
            }
        }
    }

    private func setValue(_ value: Double, of parameter: ReverbParameter) {
        noteInteraction()
        let value = Float(value)
        for app in targets {
            var settings = audioEngine.getReverbSettings(for: app)
            switch parameter {
            case .mix:
                // This slider is also the on/off control: the left edge switches reverb off.
                settings.isEnabled = value > 0.005
                if settings.isEnabled {
                    settings.wetDryMix = value
                }
            case .roomSize:
                settings.roomSize = value
            case .width:
                settings.width = value
            }
            audioEngine.setReverbSettings(settings, for: app)
        }
        refresh()
    }
}

// MARK: - EQ preset list

extension TouchBarController: NSScrubberDataSource, NSScrubberDelegate, NSScrubberFlowLayoutDelegate {
    func numberOfItems(for scrubber: NSScrubber) -> Int {
        eqPresets.count
    }

    func scrubber(_ scrubber: NSScrubber, viewForItemAt index: Int) -> NSScrubberItemView {
        let view = scrubber.makeItem(withIdentifier: Self.presetItemIdentifier, owner: nil) as? PresetItemView
            ?? PresetItemView(frame: .zero)
        view.title = eqPresets[index].name
        view.isApplied = index == appliedPresetIndex
        return view
    }

    // AppKit declares this requirement without main-actor isolation, although it is only ever
    // called on the main thread.
    nonisolated func scrubber(_ scrubber: NSScrubber, layout: NSScrubberFlowLayout, sizeForItemAt itemIndex: Int) -> NSSize {
        MainActor.assumeIsolated {
            let title = eqPresets[itemIndex].name as NSString
            let textWidth = title.size(withAttributes: [.font: PresetItemView.font]).width
            return NSSize(width: ceil(textWidth) + PresetItemView.horizontalPadding * 2, height: 30)
        }
    }

    func didBeginInteracting(with scrubber: NSScrubber) {
        noteInteraction()
    }

    func didFinishInteracting(with scrubber: NSScrubber) {
        noteInteraction()
    }

    func scrubber(_ scrubber: NSScrubber, didSelectItemAt selectedIndex: Int) {
        noteInteraction()
        // Also reached when updateControls() syncs the selection; nothing to apply then.
        guard eqPresets.indices.contains(selectedIndex), selectedIndex != appliedPresetIndex else { return }
        let settings = eqPresets[selectedIndex].settings
        for app in targets {
            audioEngine.setEQSettings(settings, for: app)
        }
        isShowingPresets = false
        refresh()
    }
}
