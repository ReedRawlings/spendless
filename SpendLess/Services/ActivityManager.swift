//
//  ActivityManager.swift
//  SpendLess
//
//  Manages Live Activity timers for temporary access sessions
//

import Foundation
import ActivityKit
import SwiftUI

@available(iOS 16.1, *)
@MainActor
final class ActivityManager {
    
    // MARK: - Singleton
    
    static let shared = ActivityManager()
    
    // MARK: - State
    
    private var currentActivity: Activity<TemporaryAccessAttributes>?
    private var updateTimer: Timer?
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Start Activity
    
    /// Start a Live Activity for a temporary access session
    func startActivity(
        appName: String,
        startTime: Date,
        endTime: Date
    ) {
        // End any existing activity first
        endActivity()
        
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return
        }
        
        let attributes = TemporaryAccessAttributes(appName: appName)
        let contentState = TemporaryAccessAttributes.ContentState(
            startTime: startTime,
            endTime: endTime,
            appName: appName
        )
        
        do {
            // staleDate = endTime lets the system flip the UI to "shield is back" even if the
            // app is suspended when the session ends (the countdown itself ticks on its own).
            let content = ActivityContent(state: contentState, staleDate: endTime)
            let activity = try Activity<TemporaryAccessAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            
            currentActivity = activity
            startUpdateTimer(endTime: endTime)
        } catch {
            // Failed to start Live Activity
        }
    }
    
    // MARK: - Update Activity
    
    /// Update the current activity's timer
    private func updateActivity(endTime: Date) {
        guard let activity = currentActivity else { return }
        
        let contentState = TemporaryAccessAttributes.ContentState(
            startTime: activity.content.state.startTime,
            endTime: endTime,
            appName: activity.attributes.appName
        )
        
        Task {
            let content = ActivityContent(state: contentState, staleDate: nil)
            await activity.update(content)
        }
    }
    
    // MARK: - End Activity
    
    /// End the current Live Activity
    func endActivity() {
        updateTimer?.invalidate()
        updateTimer = nil
        
        guard let activity = currentActivity else { return }
        
        Task {
            let finalContentState = TemporaryAccessAttributes.ContentState(
                startTime: activity.content.state.startTime,
                endTime: Date(),
                appName: activity.attributes.appName
            )
            
            let content = ActivityContent(state: finalContentState, staleDate: nil)
            await activity.end(content, dismissalPolicy: .immediate)
            currentActivity = nil
        }
    }
    
    // MARK: - Timer Management
    
    private func startUpdateTimer(endTime: Date) {
        updateTimer?.invalidate()
        
        // The widget's Text(timerInterval:) counts down by itself, so no per-second updates.
        // Just end the activity at endTime if the app is still running then; if it's suspended,
        // staleDate shows the finished state and ShieldSessionManager cleans up on next launch.
        let delay = max(0, endTime.timeIntervalSinceNow)
        updateTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.endActivity()
            }
        }
    }
    
    // MARK: - Check Active Activity
    
    /// Check if there's an active Live Activity
    var hasActiveActivity: Bool {
        return currentActivity != nil
    }
}

// MARK: - Fallback for iOS < 16.1

final class ActivityManagerFallback {
    static let shared = ActivityManagerFallback()
    
    private init() {}
    
    func startActivity(appName: String, startTime: Date, endTime: Date) {
        // No-op on older iOS versions
    }
    
    func endActivity() {
        // No-op
    }
    
    var hasActiveActivity: Bool {
        return false
    }
}

