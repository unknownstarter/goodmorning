import Flutter
import UIKit
import AVFoundation
import AudioToolbox
import EventKit

@main
@objc class AppDelegate: FlutterAppDelegate {
    private var ringtonePlayer: AVAudioPlayer?
    private var fallbackTimer: Timer?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)

        let controller = window?.rootViewController as! FlutterViewController
        let ringtoneChannel = FlutterMethodChannel(
            name: "com.goodmorning/ringtone",
            binaryMessenger: controller.binaryMessenger
        )

        ringtoneChannel.setMethodCallHandler { [weak self] (call, result) in
            switch call.method {
            case "playRingtone":
                self?.playRingtone(result: result)
            case "stopRingtone":
                self?.stopRingtone(result: result)
            default:
                result(FlutterMethodNotImplemented)
            }
        }

        let remindersChannel = FlutterMethodChannel(
            name: "com.goodmorning/reminders",
            binaryMessenger: controller.binaryMessenger
        )

        remindersChannel.setMethodCallHandler { [weak self] (call, result) in
            switch call.method {
            case "getTodayReminders":
                self?.getTodayReminders(result: result)
            default:
                result(FlutterMethodNotImplemented)
            }
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    private func playRingtone(result: @escaping FlutterResult) {
        // 오디오 세션 설정: playback + duckOthers
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .default,
                options: [.duckOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // 오디오 세션 실패해도 계속 시도
        }

        // 1) 번들 WAV 우선 (assets/sounds/ringtone.wav)
        if let key = (window?.rootViewController as? FlutterViewController)?.lookupKey(forAsset: "assets/sounds/ringtone.wav") {
            if let bundlePath = Bundle.main.path(forResource: key, ofType: nil) {
                do {
                    let url = URL(fileURLWithPath: bundlePath)
                    ringtonePlayer = try AVAudioPlayer(contentsOf: url)
                    ringtonePlayer?.numberOfLoops = -1
                    ringtonePlayer?.volume = 1.0
                    ringtonePlayer?.prepareToPlay()
                    ringtonePlayer?.play()
                    result(true)
                    return
                } catch {
                    // 번들 재생 실패 → 시스템 사운드 fallback
                }
            }
        }

        // 2) 실기기 시스템 벨소리 (기본 아이폰 벨소리)
        let candidates = [
            "/Library/Ringtones/Opening.m4r",
            "/Library/Ringtones/Reflection.m4r",
            "/Library/Ringtones/Radiate.m4r",
            "/System/Library/Audio/UISounds/nano/Opening.caf",
            "/System/Library/Audio/UISounds/New/Reflection_Haptic.caf",
        ]

        for path in candidates {
            if FileManager.default.fileExists(atPath: path) {
                do {
                    let url = URL(fileURLWithPath: path)
                    ringtonePlayer = try AVAudioPlayer(contentsOf: url)
                    ringtonePlayer?.numberOfLoops = -1
                    ringtonePlayer?.volume = 1.0
                    ringtonePlayer?.prepareToPlay()
                    ringtonePlayer?.play()
                    result(true)
                    return
                } catch {
                    continue
                }
            }
        }

        // 3) 최종 fallback: SystemSound 반복
        startSystemSoundFallback()
        result(true)
    }

    private func startSystemSoundFallback() {
        AudioServicesPlayAlertSound(1003)
        fallbackTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { _ in
            AudioServicesPlayAlertSound(1003)
        }
    }

    private func getTodayReminders(result: @escaping FlutterResult) {
        let store = EKEventStore()
        let handler: (Bool, Error?) -> Void = { granted, error in
            guard granted, error == nil else {
                DispatchQueue.main.async { result([]) }
                return
            }
            self.fetchTodayReminders(store: store, result: result)
        }

        if #available(iOS 17.0, *) {
            store.requestFullAccessToReminders(completion: handler)
        } else {
            store.requestAccess(to: .reminder, completion: handler)
        }
    }

    private func fetchTodayReminders(store: EKEventStore, result: @escaping FlutterResult) {
        let calendars = store.calendars(for: .reminder)
        let now = Date()
        let startOfDay = Calendar.current.startOfDay(for: now)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!

        let predicate = store.predicateForReminders(in: calendars)
        store.fetchReminders(matching: predicate) { reminders in
            guard let reminders = reminders else {
                DispatchQueue.main.async { result([]) }
                return
            }

            let todayReminders: [[String: Any]] = reminders.compactMap { reminder in
                guard !reminder.isCompleted else { return nil }

                if let dueDate = reminder.dueDateComponents?.date {
                    let due = Calendar.current.startOfDay(for: dueDate)
                    guard due >= startOfDay && due < endOfDay else { return nil }
                }

                var item: [String: Any] = [
                    "title": reminder.title ?? "",
                    "isCompleted": reminder.isCompleted,
                    "priority": reminder.priority,
                ]
                if let dueDate = reminder.dueDateComponents?.date {
                    item["dueDate"] = Int(dueDate.timeIntervalSince1970 * 1000)
                }
                return item
            }

            DispatchQueue.main.async { result(todayReminders) }
        }
    }

    private func stopRingtone(result: @escaping FlutterResult) {
        // 0.3초 볼륨 fade-out
        if let player = ringtonePlayer, player.isPlaying {
            let fadeSteps = 6
            let fadeInterval = 0.3 / Double(fadeSteps)
            let volumeStep = player.volume / Float(fadeSteps)

            var step = 0
            Timer.scheduledTimer(withTimeInterval: fadeInterval, repeats: true) { [weak self] timer in
                step += 1
                player.volume = max(0, player.volume - volumeStep)

                if step >= fadeSteps {
                    timer.invalidate()
                    player.stop()
                    self?.ringtonePlayer = nil

                    // 0.4초 후 세션 해제
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                        result(true)
                    }
                }
            }
        } else {
            ringtonePlayer?.stop()
            ringtonePlayer = nil
            fallbackTimer?.invalidate()
            fallbackTimer = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            result(true)
        }
    }
}
