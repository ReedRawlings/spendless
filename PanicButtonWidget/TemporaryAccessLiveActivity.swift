//
//  TemporaryAccessLiveActivity.swift
//  PanicButtonWidget
//
//  Lock Screen + Dynamic Island countdown while a blocked app is temporarily unlocked.
//  The app starts it (ActivityManager); Live Activity UI must live in a widget extension.
//

import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Activity Attributes

/// KEEP IN SYNC with `SpendLess/Widgets/TemporaryAccessActivity.swift` (same name, same fields).
/// ActivityKit matches the app's and the extension's copies by type name and Codable shape.
struct TemporaryAccessAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var startTime: Date
        var endTime: Date
        var appName: String
    }

    var appName: String
}

// MARK: - Widget

struct TemporaryAccessActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TemporaryAccessAttributes.self) { context in
            LockScreenView(state: context.state, isStale: context.isStale)
                .activityBackgroundTint(Color(red: 0.98, green: 0.96, blue: 0.93))
                .activitySystemActionForegroundColor(.black)
                .widgetURL(URL(string: "unshop://dashboard"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Pause", systemImage: "hourglass")
                        .font(.caption)
                        .foregroundStyle(Self.accent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(state: context.state, isStale: context.isStale)
                        .font(.title2.monospacedDigit().weight(.bold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.isStale
                         ? "\(context.state.appName) is blocked again"
                         : "\(context.state.appName) unlocked. It locks again when the timer ends.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                Image(systemName: "hourglass")
                    .foregroundStyle(Self.accent)
            } compactTrailing: {
                Countdown(state: context.state, isStale: context.isStale)
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .frame(maxWidth: 44)
            } minimal: {
                Image(systemName: "hourglass")
                    .foregroundStyle(Self.accent)
            }
            .widgetURL(URL(string: "unshop://dashboard"))
        }
    }

    /// Terracotta, matching `Color.spendLessPrimary` in the app's Theme
    static let accent = Color(red: 0.80, green: 0.45, blue: 0.33)
}

// MARK: - Views

/// Ticks by itself (no per-second updates from the app needed, which matters
/// because the app is usually in the background while the user is in the unlocked app).
private struct Countdown: View {
    let state: TemporaryAccessAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if isStale || state.endTime <= .now {
            Text("0:00")
        } else {
            Text(timerInterval: state.startTime...state.endTime, countsDown: true)
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct LockScreenView: View {
    let state: TemporaryAccessAttributes.ContentState
    let isStale: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "hourglass")
                .font(.title2)
                .foregroundStyle(TemporaryAccessActivityWidget.accent)

            VStack(alignment: .leading, spacing: 2) {
                Text(isStale ? "Break's over" : "\(state.appName) unlocked")
                    .font(.headline)
                    .foregroundStyle(.black)
                Text(isStale ? "Your shield is back on. Nice." : "Shield comes back on automatically")
                    .font(.caption)
                    .foregroundStyle(.black.opacity(0.6))
            }

            Spacer()

            Countdown(state: state, isStale: isStale)
                .font(.title.monospacedDigit().weight(.bold))
                .foregroundStyle(.black)
                .frame(maxWidth: 90, alignment: .trailing)
        }
        .padding()
    }
}
