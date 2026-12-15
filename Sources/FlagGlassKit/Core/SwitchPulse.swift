import Observation

/// The brief moment of extra visibility right after the language changes.
///
/// All displays observe the same instance, so they brighten and fade together.
@MainActor
@Observable
final class SwitchPulse {
    private(set) var isBoosted = false
    @ObservationIgnored private var fadeTask: Task<Void, Never>?

    func fire(holdingFor seconds: Double) {
        fadeTask?.cancel()
        isBoosted = true
        fadeTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.isBoosted = false
        }
    }

    func cancel() {
        fadeTask?.cancel()
        isBoosted = false
    }
}
