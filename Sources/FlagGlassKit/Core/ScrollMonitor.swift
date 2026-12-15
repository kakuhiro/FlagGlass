import CoreGraphics
import Observation

/// Seconds since the last input of each kind.
struct InputActivity: Equatable {
    var sinceKeyPress: Double
    var sinceClick: Double
    var sinceScroll: Double

    /// The system only reports *when* something happened, never which key or where.
    /// That is why this works without Accessibility or Input Monitoring access.
    static func current() -> InputActivity {
        func seconds(since type: CGEventType) -> Double {
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: type)
        }
        return InputActivity(
            sinceKeyPress: seconds(since: .keyDown),
            sinceClick: seconds(since: .leftMouseDown),
            sinceScroll: seconds(since: .scrollWheel)
        )
    }

    /// A click counts as input because it usually comes just before typing.
    var sinceInput: Double { min(sinceKeyPress, sinceClick) }

    /// A finger resting on a trackpad can scroll a little while clicking, so a scroll
    /// only counts once it is clearly later than the last key press or click.
    var scrolledSinceInput: Bool { sinceInput - sinceScroll >= 0.5 }

    /// Scrolling lasts until `delay` seconds after the last movement, or until the next input.
    func isScrolling(endingAfter delay: Double) -> Bool {
        scrolledSinceInput && sinceScroll < delay
    }
}

/// Tells when the user scrolls through something, so the watermark can fade meanwhile.
@MainActor
@Observable
final class ScrollMonitor {
    private(set) var isScrolling = false
    /// Whether the last scroll ended with a key press, click or switch rather than by itself.
    private(set) var wasInterrupted = false

    @ObservationIgnored private let activity: () -> InputActivity
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private var lastSwitch: ContinuousClock.Instant?

    init(activity: @escaping () -> InputActivity = InputActivity.current) {
        self.activity = activity
    }

    func start(returnDelay: Double) {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.update(returnDelay: returnDelay)
                // Checked more often while faded, so the flag is back before the typing starts.
                let interval: Duration = self.isScrolling ? .milliseconds(120) : .milliseconds(200)
                try? await Task.sleep(for: interval, tolerance: .milliseconds(40))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
        end(interrupted: true)
    }

    /// Switching the input source is a sign of typing too, even when done without a key press.
    func noteSwitch() {
        lastSwitch = .now
        end(interrupted: true)
    }

    private func update(returnDelay: Double) {
        var activity = activity()
        if let lastSwitch {
            activity.sinceKeyPress = min(activity.sinceKeyPress, lastSwitch.duration(to: .now) / .seconds(1))
        }
        if !activity.isScrolling(endingAfter: returnDelay) {
            end(interrupted: !activity.scrolledSinceInput)
        } else if !isScrolling {
            isScrolling = true
        }
    }

    private func end(interrupted: Bool) {
        guard isScrolling else { return }
        wasInterrupted = interrupted
        isScrolling = false
    }
}
