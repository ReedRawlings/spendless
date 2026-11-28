//
//  TemporaryAccessActivity.swift
//  SpendLess
//
//  Attributes for the 10-minute temporary access Live Activity.
//  The app starts/ends it (ActivityManager); the UI lives in the widget extension:
//  PanicButtonWidget/TemporaryAccessLiveActivity.swift
//

import Foundation
import ActivityKit

// MARK: - Activity Attributes

/// KEEP IN SYNC with `PanicButtonWidget/TemporaryAccessLiveActivity.swift` (same name, same fields).
/// ActivityKit matches the app's and the extension's copies by type name and Codable shape.
struct TemporaryAccessAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var startTime: Date
        var endTime: Date
        var appName: String

        var timeRemaining: TimeInterval {
            max(0, endTime.timeIntervalSinceNow)
        }

        var isExpired: Bool {
            timeRemaining <= 0
        }
    }

    var appName: String
}
