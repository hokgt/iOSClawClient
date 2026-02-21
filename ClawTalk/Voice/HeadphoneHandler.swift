//
//  HeadphoneHandler.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import AVFoundation
import MediaPlayer
import Combine

class HeadphoneHandler {
    enum ButtonEvent {
        case singlePress
        case doublePress
        case longPress
    }

    private let buttonEventSubject = PassthroughSubject<ButtonEvent, Never>()
    var buttonEventPublisher: AnyPublisher<ButtonEvent, Never> {
        buttonEventSubject.eraseToAnyPublisher()
    }

    private var commandCenter: MPRemoteCommandCenter
    private var lastPressTime: Date?
    private let doublePressInterval: TimeInterval = 0.3
    private var pressTimer: Timer?

    init() {
        commandCenter = MPRemoteCommandCenter.shared()
        setupRemoteCommands()
        setupAudioRouteNotifications()
    }

    private func setupRemoteCommands() {
        // Handle play command (single press on AirPods)
        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.addTarget { [weak self] _ in
            self?.handlePress()
            return .success
        }

        // Handle pause command
        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { [weak self] _ in
            self?.handlePress()
            return .success
        }

        // Handle toggle play/pause (headphone button)
        commandCenter.togglePlayPauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.handlePress()
            return .success
        }

        // Disable other commands to capture all button presses
        commandCenter.nextTrackCommand.isEnabled = false
        commandCenter.previousTrackCommand.isEnabled = false
    }

    private func setupAudioRouteNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(audioRouteChanged),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
    }

    @objc private func audioRouteChanged(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }

        switch reason {
        case .newDeviceAvailable:
            print("Headphones connected")

        case .oldDeviceUnavailable:
            print("Headphones disconnected")

        default:
            break
        }
    }

    private func handlePress() {
        let now = Date()

        if let lastPress = lastPressTime,
           now.timeIntervalSince(lastPress) < doublePressInterval {
            // Double press detected
            pressTimer?.invalidate()
            pressTimer = nil
            lastPressTime = nil
            buttonEventSubject.send(.doublePress)
        } else {
            // Possible single press, wait to see if there's a second press
            lastPressTime = now
            pressTimer?.invalidate()
            pressTimer = Timer.scheduledTimer(withTimeInterval: doublePressInterval, repeats: false) { [weak self] _ in
                self?.confirmSinglePress()
            }
        }
    }

    private func confirmSinglePress() {
        buttonEventSubject.send(.singlePress)
        lastPressTime = nil
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        commandCenter.playCommand.removeTarget(nil)
        commandCenter.pauseCommand.removeTarget(nil)
        commandCenter.togglePlayPauseCommand.removeTarget(nil)
    }
}
