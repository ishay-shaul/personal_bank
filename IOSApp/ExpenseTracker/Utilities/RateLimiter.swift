import Foundation
import Observation

/// Pure rate limiter. Uses an injectable monotonic clock (seconds), so changing the
/// device's wall-clock time cannot bypass it. Blocked attempts do not extend the window.
struct RateLimiter {
    static let defaultInterval: TimeInterval = 1.0

    let minInterval: TimeInterval
    private let now: () -> TimeInterval
    private var lastAllowed: TimeInterval?

    init(minInterval: TimeInterval = RateLimiter.defaultInterval,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.minInterval = minInterval
        self.now = now
    }

    /// Returns true (and records the time) only if enough time has passed since the last allowed attempt.
    mutating func attempt() -> Bool {
        let t = now()
        if let last = lastAllowed, t >= last, t - last < minInterval {
            return false
        }
        lastAllowed = t
        return true
    }
}

/// Shared limiter for every user-initiated insert/delete of an Expense.
@Observable
final class ExpenseActionLimiter {
    @ObservationIgnored private var limiter = RateLimiter()

    /// True if the add/delete action may proceed now.
    func attempt() -> Bool { limiter.attempt() }
}
