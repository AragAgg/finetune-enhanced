// FineTune/TouchBar/SystemTouchBar.swift
import AppKit

/// Thin wrapper over the private Touch Bar SPI that lets a background app keep an item in the
/// Control Strip and present a Touch Bar regardless of which app is frontmost.
///
/// Public AppKit only shows a Touch Bar for the key window of the active app, which never applies
/// to a menu bar app. Everything here is resolved at runtime, so a Mac without a Touch Bar (or a
/// future macOS that drops the SPI) simply reports `isAvailable == false`.
@MainActor
enum SystemTouchBar {
    private typealias SetPresenceFunction = @convention(c) (NSString, Bool) -> Void
    private typealias ShowsCloseBoxFunction = @convention(c) (Bool) -> Void
    private typealias PresentFunction = @convention(c) (AnyClass, Selector, NSTouchBar, Int, NSString?) -> Void

    private static let framework = dlopen(
        "/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation",
        RTLD_LAZY
    )

    private static let setPresence: SetPresenceFunction? = symbol("DFRElementSetControlStripPresenceForIdentifier")
    private static let showsCloseBox: ShowsCloseBoxFunction? = symbol("DFRSystemModalShowsCloseBoxWhenFrontMost")

    private static let addTrayItemSelector = NSSelectorFromString("addSystemTrayItem:")
    private static let removeTrayItemSelector = NSSelectorFromString("removeSystemTrayItem:")
    private static let presentSelector = NSSelectorFromString("presentSystemModalTouchBar:placement:systemTrayItemIdentifier:")
    private static let minimizeSelector = NSSelectorFromString("minimizeSystemModalTouchBar:")
    private static let dismissSelector = NSSelectorFromString("dismissSystemModalTouchBar:")

    private static func symbol<T>(_ name: String) -> T? {
        guard let framework, let pointer = dlsym(framework, name) else { return nil }
        return unsafeBitCast(pointer, to: T.self)
    }

    /// True when every piece of SPI this wrapper relies on is present.
    static var isAvailable: Bool {
        setPresence != nil
            && NSTouchBarItem.responds(to: addTrayItemSelector)
            && NSTouchBarItem.responds(to: removeTrayItemSelector)
            && NSTouchBar.responds(to: presentSelector)
            && NSTouchBar.responds(to: minimizeSelector)
            && NSTouchBar.responds(to: dismissSelector)
    }

    /// Puts `item` in the Control Strip, where it stays visible while any app is frontmost.
    static func addToControlStrip(_ item: NSTouchBarItem) {
        guard isAvailable else { return }
        _ = (NSTouchBarItem.self as AnyObject).perform(addTrayItemSelector, with: item)
        setPresence?(item.identifier.rawValue as NSString, true)
    }

    /// Takes the Control Strip slot back. The strip has a single slot for third-party items and
    /// the system's Now Playing button claims it whenever media starts playing.
    static func reclaimControlStripSlot(for item: NSTouchBarItem) {
        guard isAvailable else { return }
        setPresence?(item.identifier.rawValue as NSString, true)
    }

    static func removeFromControlStrip(_ item: NSTouchBarItem) {
        guard isAvailable else { return }
        setPresence?(item.identifier.rawValue as NSString, false)
        _ = (NSTouchBarItem.self as AnyObject).perform(removeTrayItemSelector, with: item)
    }

    /// Presents `touchBar` over the frontmost app's Touch Bar. It stays up across app switches
    /// until the user taps its close box or it is minimized/dismissed.
    ///
    /// - Parameters:
    ///   - fullWidth: Hide the Control Strip and give the bar the whole Touch Bar.
    ///   - animated: Grow the bar out of `trayItem`. Without it the bar simply appears.
    static func present(_ touchBar: NSTouchBar, from trayItem: NSTouchBarItem, fullWidth: Bool = false, animated: Bool = true) {
        guard isAvailable, let method = class_getClassMethod(NSTouchBar.self, presentSelector) else { return }
        showsCloseBox?(true)
        let implementation = unsafeBitCast(method_getImplementation(method), to: PresentFunction.self)
        // Placement 0 keeps the Control Strip on screen next to the presented bar; 1 replaces it.
        // The grow animation starts from the tray item, so naming none skips it.
        let identifier = animated ? trayItem.identifier.rawValue as NSString : nil
        implementation(NSTouchBar.self, presentSelector, touchBar, fullWidth ? 1 : 0, identifier)
    }

    /// Collapses `touchBar` back into its Control Strip item.
    static func minimize(_ touchBar: NSTouchBar) {
        guard isAvailable else { return }
        _ = (NSTouchBar.self as AnyObject).perform(minimizeSelector, with: touchBar)
    }

    static func dismiss(_ touchBar: NSTouchBar) {
        guard isAvailable else { return }
        _ = (NSTouchBar.self as AnyObject).perform(dismissSelector, with: touchBar)
    }
}
