//
//  FeedingAttributes.swift
//  PicPetCompanionLiveActivity
//
//  Shared between host app and widget extension. Two distinct kinds of
//  Live Activity:
//
//  - .nudge:    A group member is composing a photo — show "Sarah is about
//               to feed Mochi" with a soft countdown ring. This is the
//               replacement for the manipulative push.
//  - .critical: Hunger is critical AND no one is composing. Surfaces a calm
//               "Mochi is hungry — 2h 14m until starves" instead of a
//               panic-inducing push.
//
//  Why two phases in one ContentState: ActivityKit on iOS 17 throttles
//  push frequency and rejects too-many-concurrent activities. Modeling
//  both states under one activity per-pet lets us start once and update.
//

import ActivityKit

public enum FeedingPhase: String, Codable, Hashable {
    case nudge      // group member is composing
    case critical   // hunger critical, no one composing
}

public struct FeedingAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var phase: FeedingPhase
        public var petName: String
        public var petEmoji: String
        public var hunger: Double               // 0..1
        public var hoursUntilStarves: Double
        // Populated only when phase == .nudge
        public var composerName: String?
        public var composerEmoji: String?
        public var secondsSinceComposeStart: Int?

        public init(phase: FeedingPhase, petName: String, petEmoji: String,
                    hunger: Double, hoursUntilStarves: Double,
                    composerName: String? = nil, composerEmoji: String? = nil,
                    secondsSinceComposeStart: Int? = nil) {
            self.phase = phase
            self.petName = petName
            self.petEmoji = petEmoji
            self.hunger = hunger
            self.hoursUntilStarves = hoursUntilStarves
            self.composerName = composerName
            self.composerEmoji = composerEmoji
            self.secondsSinceComposeStart = secondsSinceComposeStart
        }
    }

    public var petId: String
    public init(petId: String) { self.petId = petId }
}
