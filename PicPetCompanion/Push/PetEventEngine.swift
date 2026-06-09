//
//  PetEventEngine.swift
//  PicPetCompanion
//
//  Single source of truth for pet state + group events + Live Activity
//  lifecycle. In production this consumes APNs pushes triggered by your
//  backend (compose-photo event → Live Activity nudge; hunger-tick event →
//  critical Live Activity). The demo simulates both flows so the UI is
//  fully exercisable locally.
//
//  The "Quiet Mode" is the headline UX: a UserDefaults-backed setting that
//  the user can flip to swap loud pushes for ambient widget/Live Activity
//  surfaces only. Directly addresses the TW App Store review complaint
//  about emotionally manipulative notifications.
//

import Foundation
import ActivityKit
import UserNotifications
import Observation

@MainActor
@Observable
final class PetEventEngine {
    static let shared = PetEventEngine()

    private(set) var pet: Pet = .demo
    private(set) var group: PetGroup = .demo
    private(set) var feedLog: [FeedEvent] = FeedEvent.demoLog
    private(set) var activeNudgeComposer: GroupMember?

    /// Quiet Mode swaps push notifications for ambient surfaces only.
    /// Persists across launches.
    var quietMode: Bool {
        get { UserDefaults.standard.bool(forKey: "lh.quiet_mode") }
        set { UserDefaults.standard.set(newValue, forKey: "lh.quiet_mode") }
    }

    private var activeActivity: Activity<FeedingAttributes>?
    private var composeStartedAt: Date?
    private var ticker: Task<Void, Never>?

    private init() {}

    // MARK: - Permissions

    func requestNotificationPermissions() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    // MARK: - Demo affordances

    /// Simulates a remote APNs push: a group member opens the camera.
    /// Fires a Live Activity in `.nudge` phase.
    func simulateGroupMemberComposing(_ member: GroupMember) {
        endActivity()
        activeNudgeComposer = member
        composeStartedAt = Date()
        if quietMode {
            // Quiet mode: only the Live Activity fires, no push.
            startActivity(phase: .nudge)
        } else {
            // Otherwise: schedule the local notification we'd normally send.
            scheduleNudgePush(from: member)
            startActivity(phase: .nudge)
        }
        startTicker()
    }

    /// Simulates the pet entering critical hunger.
    func simulateCriticalHunger() {
        endActivity()
        activeNudgeComposer = nil
        composeStartedAt = nil
        startActivity(phase: .critical)
    }

    /// Simulates the composer actually submitting the photo — pet gets fed.
    func feedFromActiveNudge(caption: String = "the moment") {
        guard let member = activeNudgeComposer else { return }
        let event = FeedEvent(
            id: "evt_" + UUID().uuidString.prefix(6).lowercased(),
            petId: pet.id,
            groupMemberId: member.id,
            groupMemberName: member.displayName,
            kind: .fed, at: Date(), caption: caption
        )
        feedLog.insert(event, at: 0)
        pet.hunger = min(1.0, pet.hunger + 0.4)
        pet.lastFedAt = Date()
        endActivity()
        activeNudgeComposer = nil
        composeStartedAt = nil
    }

    func clearNudge() {
        activeNudgeComposer = nil
        composeStartedAt = nil
        endActivity()
    }

    // MARK: - Live Activity lifecycle

    private func startActivity(phase: FeedingPhase) {
        endActivity()
        let attrs = FeedingAttributes(petId: pet.id)
        let state = makeState(phase: phase)
        do {
            let content = ActivityContent(state: state, staleDate: nil)
            activeActivity = try Activity.request(
                attributes: attrs, content: content, pushType: nil)
        } catch {
            print("[Engine] activity request failed: \(error)")
        }
    }

    private func endActivity() {
        ticker?.cancel()
        ticker = nil
        guard let a = activeActivity else { return }
        Task {
            await a.end(a.content, dismissalPolicy: .immediate)
        }
        activeActivity = nil
    }

    private func updateActivity() {
        guard let a = activeActivity else { return }
        let phase: FeedingPhase = activeNudgeComposer == nil ? .critical : .nudge
        let state = makeState(phase: phase)
        Task {
            await a.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func makeState(phase: FeedingPhase) -> FeedingAttributes.ContentState {
        let secs: Int? = composeStartedAt.map { Int(Date().timeIntervalSince($0)) }
        return .init(
            phase: phase,
            petName: pet.name,
            petEmoji: pet.emoji,
            hunger: pet.hunger,
            hoursUntilStarves: pet.hoursUntilStarves,
            composerName: activeNudgeComposer?.displayName,
            composerEmoji: activeNudgeComposer?.avatarEmoji,
            secondsSinceComposeStart: secs
        )
    }

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await MainActor.run {
                    self?.updateActivity()
                }
            }
        }
    }

    // MARK: - Local notifications (the "loud" path)

    private func scheduleNudgePush(from member: GroupMember) {
        let content = UNMutableNotificationContent()
        content.title = "\(member.displayName) is about to feed \(pet.name)"
        content.body = "Tap to peek before they post."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let req = UNNotificationRequest(identifier: "nudge_\(member.id)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }
}
