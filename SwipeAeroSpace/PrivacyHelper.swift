import Cocoa

/// How much of the event stream macOS lets the app use.
enum EventAccess {
    /// Accessibility: the tap can also swallow keys while the overview is open.
    case full
    /// Input Monitoring: the tap can only watch, which is enough for swipes.
    case listenOnly
    case none

    /// Checks what is granted, without prompting.
    static var current: EventAccess {
        if AXIsProcessTrusted() { return .full }
        if CGPreflightListenEventAccess() { return .listenOnly }
        return .none
    }

    /// Asks for Input Monitoring. Some macOS 27 builds show no dialog, in which
    /// case the user adds the app in Privacy & Security > Input Monitoring.
    static func request() {
        _ = CGRequestListenEventAccess()
    }

    static func openSettings() {
        guard
            let url = URL(
                string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
            )
        else { return }
        NSWorkspace.shared.open(url)
    }
}
