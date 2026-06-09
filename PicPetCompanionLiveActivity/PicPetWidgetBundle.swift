//
//  PicPetWidgetBundle.swift
//  PicPetCompanionLiveActivity
//
//  Holds three surfaces:
//  - PetStatusWidget       : home/lock screen widget showing hunger + last fed
//  - FeedingLiveActivity   : Live Activity (nudge / critical phases)
//

import WidgetKit
import SwiftUI
import ActivityKit

@main
struct PicPetWidgetBundle: WidgetBundle {
    var body: some Widget {
        PetStatusWidget()
        FeedingLiveActivity()
    }
}

// MARK: - PetStatusWidget

struct PetStatusEntry: TimelineEntry {
    let date: Date
    let petName: String
    let petEmoji: String
    let hunger: Double
    let cleanliness: Double
    let hoursUntilStarves: Double
    let lastFeederName: String
    let lastFeederEmoji: String

    static let preview = PetStatusEntry(
        date: Date(),
        petName: "Mochi",
        petEmoji: "🐱",
        hunger: 0.18,
        cleanliness: 0.62,
        hoursUntilStarves: 2.7,
        lastFeederName: "Sarah",
        lastFeederEmoji: "🦊"
    )
}

struct PetStatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> PetStatusEntry { .preview }
    func getSnapshot(in context: Context, completion: @escaping (PetStatusEntry) -> Void) {
        completion(.preview)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PetStatusEntry>) -> Void) {
        // Refresh every 30 minutes — real app writes new entries to App Group
        // storage after each push and calls WidgetCenter.reloadTimelines.
        let next = Date().addingTimeInterval(1800)
        completion(Timeline(entries: [.preview], policy: .after(next)))
    }
}

struct PetStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PetStatusWidget", provider: PetStatusProvider()) { entry in
            PetStatusWidgetView(entry: entry)
                .containerBackground(for: .widget) { background(for: entry) }
        }
        .configurationDisplayName("Pet status")
        .description("Hunger, cleanliness, and the last person who fed your pet.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }

    private func background(for entry: PetStatusEntry) -> some View {
        let tint: Color = entry.hoursUntilStarves < 3 ? .red
                       : entry.hoursUntilStarves < 6 ? .orange
                       : .indigo
        return LinearGradient(colors: [tint.opacity(0.85), tint.opacity(0.55)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct PetStatusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PetStatusEntry

    var body: some View {
        switch family {
        case .systemMedium:         medium
        case .accessoryRectangular: rectangular
        case .accessoryCircular:    circular
        default:                    small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.petEmoji).font(.system(size: 36))
            Text(entry.petName).font(.caption.weight(.semibold)).foregroundStyle(.white)
            hungerBar
            Text(starvesLabel)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.85))
            Spacer(minLength: 0)
        }
    }

    private var medium: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.petEmoji).font(.system(size: 44))
                Text(entry.petName).font(.headline).foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 8) {
                hungerBar
                cleanBar
                HStack(spacing: 4) {
                    Text(entry.lastFeederEmoji)
                    Text("\(entry.lastFeederName) last fed")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                Text(starvesLabel)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.85))
            }
            Spacer(minLength: 0)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(entry.petEmoji)
                Text(entry.petName).font(.headline)
            }
            Text("Hunger \(Int(entry.hunger * 100))% · \(starvesLabel)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var circular: some View {
        Gauge(value: entry.hunger) {
            Text(entry.petEmoji)
        } currentValueLabel: {
            Text("\(Int(entry.hoursUntilStarves))h")
                .font(.caption2.monospacedDigit())
        }
        .gaugeStyle(.accessoryCircular)
        .tint(entry.hoursUntilStarves < 3 ? .red : .orange)
    }

    private var hungerBar: some View {
        labelledBar(label: "Hunger", value: entry.hunger,
                    tint: entry.hoursUntilStarves < 3 ? .red : .yellow)
    }

    private var cleanBar: some View {
        labelledBar(label: "Clean", value: entry.cleanliness, tint: .cyan)
    }

    private func labelledBar(label: String, value: Double, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.85))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(.white.opacity(0.2))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(tint)
                        .frame(width: geo.size.width * CGFloat(value))
                }
            }
            .frame(height: 6)
        }
    }

    private var starvesLabel: String {
        let h = entry.hoursUntilStarves
        if h < 1 { return "Starves in \(Int(h * 60))m" }
        return String(format: "Starves in %.1fh", h)
    }
}

// MARK: - FeedingLiveActivity

struct FeedingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FeedingAttributes.self) { context in
            lockScreen(context.state)
                .padding()
                .activityBackgroundTint(Color.black.opacity(0.5))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.state.petEmoji).font(.title2)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(Int(context.state.hunger * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.yellow)
                }
                DynamicIslandExpandedRegion(.center) {
                    switch context.state.phase {
                    case .nudge:
                        Text(nudgeText(context.state)).font(.headline)
                    case .critical:
                        Text("\(context.state.petName) is hungry").font(.headline)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    bottomLine(context.state)
                }
            } compactLeading: {
                Text(context.state.petEmoji)
            } compactTrailing: {
                Text(compactTrailingText(context.state))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.yellow)
            } minimal: {
                Text(context.state.petEmoji)
            }
        }
    }

    @ViewBuilder
    private func lockScreen(_ s: FeedingAttributes.ContentState) -> some View {
        switch s.phase {
        case .nudge:
            HStack(spacing: 12) {
                Text(s.composerEmoji ?? "🙂").font(.system(size: 36))
                VStack(alignment: .leading, spacing: 2) {
                    Text(nudgeText(s))
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Hunger \(Int(s.hunger * 100))% · \(starvesLabel(s))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Text(s.petEmoji).font(.system(size: 36))
            }
        case .critical:
            HStack(spacing: 12) {
                Text(s.petEmoji).font(.system(size: 36))
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(s.petName) is hungry")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(starvesLabel(s))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.7))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.2))
                            RoundedRectangle(cornerRadius: 3)
                                .fill(.red)
                                .frame(width: geo.size.width * CGFloat(s.hunger))
                        }
                    }
                    .frame(height: 6)
                }
                Spacer()
            }
        }
    }

    private func nudgeText(_ s: FeedingAttributes.ContentState) -> String {
        guard let composer = s.composerName else { return "Feeding soon" }
        return "\(composer) is about to feed \(s.petName)"
    }

    private func starvesLabel(_ s: FeedingAttributes.ContentState) -> String {
        let h = s.hoursUntilStarves
        if h < 1 { return "Starves in \(Int(h * 60)) min" }
        return String(format: "Starves in %.1fh", h)
    }

    private func compactTrailingText(_ s: FeedingAttributes.ContentState) -> String {
        if let sec = s.secondsSinceComposeStart, s.phase == .nudge {
            return formatSecs(sec)
        }
        return "\(Int(s.hunger * 100))%"
    }

    private func bottomLine(_ s: FeedingAttributes.ContentState) -> some View {
        HStack {
            Text(starvesLabel(s))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Spacer()
            if let sec = s.secondsSinceComposeStart, s.phase == .nudge {
                Text("Composing \(formatSecs(sec))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func formatSecs(_ s: Int) -> String {
        let m = s / 60, r = s % 60
        return String(format: "%d:%02d", m, r)
    }
}
