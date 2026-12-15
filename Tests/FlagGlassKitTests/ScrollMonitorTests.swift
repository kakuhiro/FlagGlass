import Testing
@testable import FlagGlassKit

@MainActor
@Suite("Scroll detection")
struct ScrollMonitorTests {
    private func isScrolling(key: Double, click: Double, scroll: Double) -> Bool {
        InputActivity(sinceKeyPress: key, sinceClick: click, sinceScroll: scroll).isScrolling(endingAfter: 3)
    }

    @Test("Scrolling starts at once and ends a few seconds after the last movement")
    func scrolling() {
        #expect(isScrolling(key: 2, click: 60, scroll: 0))
        #expect(isScrolling(key: 60, click: 60, scroll: 2.9))
        #expect(!isScrolling(key: 60, click: 60, scroll: 3))
    }

    @Test("A key press or click ends it immediately")
    func input() {
        #expect(!isScrolling(key: 0, click: 60, scroll: 1))
        #expect(!isScrolling(key: 60, click: 0, scroll: 1))
    }

    @Test("A slight scroll that comes with a click does not count")
    func accidentalScroll() {
        #expect(!isScrolling(key: 60, click: 0.3, scroll: 0.1))
    }

    @Test("Doing nothing at all is not scrolling")
    func idle() {
        #expect(!isScrolling(key: 600, click: 600, scroll: 600))
    }

    @Test("The monitor follows the activity and knows how a scroll ended")
    func monitor() async throws {
        var activity = InputActivity(sinceKeyPress: 60, sinceClick: 60, sinceScroll: 60)
        let monitor = ScrollMonitor { activity }
        monitor.start(returnDelay: 3)
        defer { monitor.stop() }
        func settle() async throws { try await Task.sleep(for: .milliseconds(500)) }

        try await settle()
        #expect(!monitor.isScrolling)

        activity.sinceScroll = 0
        try await settle()
        #expect(monitor.isScrolling)

        activity.sinceScroll = 3
        try await settle()
        #expect(!monitor.isScrolling)
        #expect(!monitor.wasInterrupted)

        activity.sinceScroll = 0.5
        try await settle()
        #expect(monitor.isScrolling)

        activity.sinceKeyPress = 0
        try await settle()
        #expect(!monitor.isScrolling)
        #expect(monitor.wasInterrupted)

        activity.sinceKeyPress = 60
        try await settle()
        #expect(monitor.isScrolling)

        monitor.noteSwitch()
        #expect(!monitor.isScrolling)
        #expect(monitor.wasInterrupted)
    }
}
