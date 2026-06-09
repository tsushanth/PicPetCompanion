//
//  Pet.swift
//  PicPetCompanion
//
//  Domain shapes for the demo, mirroring PicPet's public surface: a small
//  private friend group co-raises one Pet by submitting real-life photos
//  that map to Feed events. The pet has a hunger meter that decays over
//  time; if no one in the group submits before it hits zero, the pet dies.
//
//  The "anticipation moment" — when hunger is critical AND a group member
//  has the camera open — is what the Live Activity replaces today's
//  manipulative push notification with.
//

import Foundation
import SwiftUI

struct Pet: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let emoji: String           // "🐱" / "🐰" / "🦊" — stand-in for sprite
    var level: Int
    /// 0.0 = died, 1.0 = full. Tick clock in EventEngine.
    var hunger: Double
    /// 0.0 = filthy, 1.0 = squeaky clean. Less time-pressured than hunger.
    var cleanliness: Double
    var lastFedAt: Date
    var groupId: String

    var hoursUntilStarves: Double {
        // Linear decay model — real PicPet probably uses sigmoid + group-size
        // multipliers. The Live Activity only kicks in at critical, so the
        // exact curve matters less than the threshold.
        max(0, hunger * 48)  // 48h from full to empty
    }

    var isCritical: Bool { hoursUntilStarves < 3 }
}

struct PetGroup: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    var members: [GroupMember]
    /// Member id of the user who is currently composing a photo (mirrors
    /// the typing-indicator pattern in iMessage). When non-nil, the
    /// receiving members get a Live Activity nudge.
    var currentlyComposing: String?
}

struct GroupMember: Identifiable, Codable, Hashable {
    let id: String
    let displayName: String
    let avatarEmoji: String
    let feedCountThisWeek: Int
}

enum FeedEventKind: String, Codable {
    case fed
    case cleaned
    case revived
    case missed
}

struct FeedEvent: Identifiable, Codable, Hashable {
    let id: String
    let petId: String
    let groupMemberId: String
    let groupMemberName: String
    let kind: FeedEventKind
    let at: Date
    /// Free-text caption attached to the photo. Empty for cleaned/missed.
    let caption: String
}

extension Pet {
    static let demo = Pet(
        id: "pet_mochi",
        name: "Mochi",
        emoji: "🐱",
        level: 7,
        hunger: 0.18,            // Critical — under 3h until starves
        cleanliness: 0.62,
        lastFedAt: Date().addingTimeInterval(-44 * 3600),
        groupId: "grp_friends"
    )
}

extension PetGroup {
    static let demo = PetGroup(
        id: "grp_friends",
        name: "Mochi Squad",
        members: [
            GroupMember(id: "m_jimmy", displayName: "Jimmy", avatarEmoji: "🐰", feedCountThisWeek: 11),
            GroupMember(id: "m_sarah", displayName: "Sarah", avatarEmoji: "🦊", feedCountThisWeek: 7),
            GroupMember(id: "m_alex",  displayName: "Alex",  avatarEmoji: "🐼", feedCountThisWeek: 4),
            GroupMember(id: "m_you",   displayName: "You",   avatarEmoji: "🐯", feedCountThisWeek: 9),
        ],
        currentlyComposing: nil
    )
}

extension FeedEvent {
    static let demoLog: [FeedEvent] = [
        FeedEvent(id: "e1", petId: "pet_mochi", groupMemberId: "m_jimmy",
                  groupMemberName: "Jimmy", kind: .fed,
                  at: Date().addingTimeInterval(-44 * 3600),
                  caption: "post-run latte"),
        FeedEvent(id: "e2", petId: "pet_mochi", groupMemberId: "m_sarah",
                  groupMemberName: "Sarah", kind: .cleaned,
                  at: Date().addingTimeInterval(-30 * 3600),
                  caption: ""),
        FeedEvent(id: "e3", petId: "pet_mochi", groupMemberId: "m_alex",
                  groupMemberName: "Alex", kind: .missed,
                  at: Date().addingTimeInterval(-12 * 3600),
                  caption: ""),
    ]
}
