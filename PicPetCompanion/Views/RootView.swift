//
//  RootView.swift
//  PicPetCompanion
//
//  Single-screen layout: demo framing → pet status hero → Quiet Mode toggle
//  → "simulate hardware/group event" buttons → recent feed log. Mirrors the
//  PicPet app's tone (warm, low-friction) while making the Quiet Mode swap
//  the headline.
//

import SwiftUI

struct RootView: View {
    @Environment(PetEventEngine.self) private var engine
    @State private var quietMode: Bool = PetEventEngine.shared.quietMode

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                demoIntroCard
                if let phase = engine.currentLiveActivityPhase {
                    liveActivityBanner(phase: phase)
                }
                petHero
                quietModeCard
                simulators
                feedLog
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(LinearGradient(colors: [Color(white: 0.07), Color(white: 0.12)],
                                   startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea())
        .onChange(of: quietMode) { _, newValue in
            engine.quietMode = newValue
        }
    }

    // MARK: - Live Activity banner (in-app mirror of lock-screen state)

    @ViewBuilder
    private func liveActivityBanner(phase: FeedingPhase) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(phase == .nudge ? Color.indigo : Color.red)
                    .frame(width: 8, height: 8)
                Text("Live Activity active")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(phase == .nudge ? "NUDGE" : "CRITICAL")
                    .font(.caption2.weight(.heavy))
                    .tracking(1.5)
                    .foregroundStyle(phase == .nudge ? .indigo : .red)
            }
            switch phase {
            case .nudge:
                if let composer = engine.activeNudgeComposer {
                    HStack(spacing: 6) {
                        Text(composer.avatarEmoji).font(.title3)
                        Text("\(composer.displayName) is about to feed \(engine.pet.name)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                }
                Text("Lock the phone to see this in the Dynamic Island.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            case .critical:
                HStack(spacing: 6) {
                    Text(engine.pet.emoji).font(.title3)
                    Text("\(engine.pet.name) is hungry · \(format(engine.pet.hoursUntilStarves))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                }
                Text("Same urgency as a push, no haptic guilt.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(14)
        .background(
            (phase == .nudge ? Color.indigo : Color.red).opacity(0.18),
            in: RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - Demo intro

    private var demoIntroCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill").foregroundStyle(.yellow)
                Text("Demo: PicPet ambient notification layer")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            Text("Tap a group member below to simulate them composing a photo — fires a Live Activity nudge instead of a push. Tap 'Critical hunger' to simulate the death-clock state. Flip Quiet Mode to swap loud push notifications for ambient widget/Live Activity surfaces only.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(14)
        .background(Color.yellow.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Pet hero

    private var petHero: some View {
        VStack(spacing: 10) {
            Text(engine.pet.emoji).font(.system(size: 96))
            Text(engine.pet.name).font(.title.bold()).foregroundStyle(.white)
            Text("Level \(engine.pet.level) · \(engine.group.name)")
                .font(.caption).foregroundStyle(.white.opacity(0.6))
            HStack(spacing: 16) {
                statTile(label: "Hunger", value: engine.pet.hunger,
                         tint: engine.pet.isCritical ? .red : .yellow)
                statTile(label: "Clean", value: engine.pet.cleanliness, tint: .cyan)
            }
            if engine.pet.isCritical {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                    Text("Starves in \(format(engine.pet.hoursUntilStarves))")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.red)
                }
                .padding(.top, 4)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
    }

    private func statTile(label: String, value: Double, tint: Color) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.caption2.weight(.bold)).foregroundStyle(.white.opacity(0.6))
            Text("\(Int(value * 100))%")
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(.white)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.15))
                    RoundedRectangle(cornerRadius: 3).fill(tint)
                        .frame(width: geo.size.width * CGFloat(value))
                }
            }
            .frame(height: 5)
        }
        .padding(10)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Quiet mode

    private var quietModeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "moon.zzz.fill").foregroundStyle(.indigo)
                Text("Quiet Mode").font(.headline).foregroundStyle(.white)
                Spacer()
                Toggle("", isOn: $quietMode).labelsHidden().tint(.indigo)
            }
            Text("Swap push notifications for ambient surfaces only — Home Screen widget + Live Activity. Same urgency, no guilt.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(14)
        .background(Color.indigo.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Simulators

    private var simulators: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Simulate a group event")
                .font(.caption).foregroundStyle(.white.opacity(0.6))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(engine.group.members.filter { $0.id != "m_you" }) { member in
                        Button {
                            engine.simulateGroupMemberComposing(member)
                        } label: {
                            VStack(spacing: 4) {
                                Text(member.avatarEmoji).font(.system(size: 28))
                                Text(member.displayName).font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text("is composing").font(.caption2)
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            .frame(width: 96, height: 96)
                            .background(Color.white.opacity(0.07),
                                        in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        engine.simulateCriticalHunger()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.title2).foregroundStyle(.red)
                            Text("Critical")
                                .font(.caption2.weight(.semibold)).foregroundStyle(.white)
                            Text("hunger").font(.caption2).foregroundStyle(.white.opacity(0.6))
                        }
                        .frame(width: 96, height: 96)
                        .background(Color.red.opacity(0.15),
                                    in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 10) {
                Button {
                    engine.feedFromActiveNudge(caption: "weekend coffee")
                } label: {
                    Label("Feed now", systemImage: "fork.knife")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.green, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                Button {
                    engine.clearNudge()
                } label: {
                    Label("Stop activity", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
            .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Feed log

    private var feedLog: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent activity").font(.caption).foregroundStyle(.white.opacity(0.6))
            ForEach(engine.feedLog) { e in
                HStack(spacing: 10) {
                    Image(systemName: icon(for: e.kind))
                        .foregroundStyle(color(for: e.kind))
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(headline(for: e)).font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        if !e.caption.isEmpty {
                            Text("\u{201C}\(e.caption)\u{201D}")
                                .font(.caption.italic())
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        Text(e.at.formatted(.relative(presentation: .named)))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    Spacer()
                }
                .padding(12)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func headline(for e: FeedEvent) -> String {
        switch e.kind {
        case .fed:     return "\(e.groupMemberName) fed \(engine.pet.name)"
        case .cleaned: return "\(e.groupMemberName) cleaned up"
        case .missed:  return "\(e.groupMemberName) missed today"
        case .revived: return "\(e.groupMemberName) revived \(engine.pet.name)"
        }
    }

    private func icon(for kind: FeedEventKind) -> String {
        switch kind {
        case .fed:     return "fork.knife"
        case .cleaned: return "shower.fill"
        case .missed:  return "questionmark.circle.fill"
        case .revived: return "sparkles"
        }
    }

    private func color(for kind: FeedEventKind) -> Color {
        switch kind {
        case .fed:     return .green
        case .cleaned: return .cyan
        case .missed:  return .gray
        case .revived: return .yellow
        }
    }

    private func format(_ hours: Double) -> String {
        if hours < 1 { return "\(Int(hours * 60)) min" }
        return String(format: "%.1fh", hours)
    }
}
