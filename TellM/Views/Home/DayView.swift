import SwiftUI

/// One day: breakfast, lunch and dinner, what's planned, and who's eating.
/// Read-only on purpose: only tomorrow gets reviewed, anything further ahead
/// is M's draft and changes through Tell M. A locked menu replaces the draft.
/// Pushed from a box in "This week".
struct DayView: View {
    let dayID: Int
    let viewModel: TodayViewModel
    let openReview: () -> Void
    let openProgress: (String) -> Void

    var body: some View {
        ScrollView {
            if let day = viewModel.day(id: dayID) {
                VStack(alignment: .leading, spacing: 20) {
                    header(day)

                    if let plan = day.plan {
                        PlanBanner(plan: plan) { openProgress(plan.id) }
                    } else {
                        StatusNote(day: day, openReview: openReview)
                    }

                    VStack(spacing: 12) {
                        ForEach(day.plan?.meals ?? day.meals) { meal in
                            MealCard(meal: meal, members: viewModel.members)
                        }
                    }

                    if day.status != .draft {
                        Text("Want to change something? Tell M from Home.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            } else {
                ErrorBanner(error: .dataCorrupted, actionTitle: nil)
                    .padding(20)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ day: TodayViewModel.WeekDay) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow(text: day.isToday ? "Today" : day.date.formatted(.dateTime.weekday(.wide)))
            Text(day.date.formatted(.dateTime.day().month(.wide)))
                .font(.display)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle(day))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func subtitle(_ day: TodayViewModel.WeekDay) -> String {
        switch day.status {
        case .today: "\(day.meals.count) meals today, cooked by Lakshmi"
        case .review: "M's menu, ready for your review"
        case .locked: "Locked in by you"
        case .autoApproved: "M's menu, approved automatically"
        case .draft: "M's draft, not final yet"
        }
    }
}

/// Explains where a day without a locked plan stands, and what you can do.
private struct StatusNote: View {
    let day: TodayViewModel.WeekDay
    let openReview: () -> Void

    var body: some View {
        switch day.status {
        case .today, .locked:
            EmptyView()
        case .review:
            HStack(spacing: 12) {
                icon("checklist")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ready for review").font(.headlineRounded)
                    Text("Lock it in tonight so Lakshmi can prep.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button("Review", action: openReview)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.onLavender)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Theme.lavender, in: Capsule())
                    .buttonStyle(.plain)
            }
            .padding(14)
            .background(Theme.lavender.opacity(0.18), in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
        case .draft:
            note(symbol: "pencil.and.list.clipboard",
                 title: "This is M's draft",
                 text: "You'll review it \(reviewDay) evening, along with any requests from the family. Want something specific? Tell M from Home.")
        case .autoApproved:
            note(symbol: "sparkles",
                 title: "M will approve this",
                 text: "You asked M to approve weekday menus on its own. Want something different? Tell M from Home.")
        }
    }

    private var reviewDay: String {
        let date = day.reviewDay()
        return Calendar.current.isDateInTomorrow(date) ? "tomorrow" : "on " + date.formatted(.dateTime.weekday(.wide))
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .foregroundStyle(Theme.onLavender)
            .frame(width: 36, height: 36)
            .background(Theme.lavender, in: Circle())
            .accessibilityHidden(true)
    }

    private func note(symbol: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            icon(symbol)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headlineRounded)
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous)
                .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        )
        .accessibilityElement(children: .combine)
    }
}

/// A locked plan on this day, with its live progress.
private struct PlanBanner: View {
    let plan: Confirmation
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(Theme.onLavender)
                    .frame(width: 36, height: 36)
                    .background(Theme.lavender, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(plan.title).font(.headlineRounded)
                    Text(plan.isComplete ? "All sorted" : "\(plan.completedCount) of \(plan.steps.count) done · see progress")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Theme.ink)
            .padding(14)
            .background(Theme.lavender.opacity(0.18), in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(plan.title). \(plan.completedCount) of \(plan.steps.count) steps done.")
        .accessibilityHint("Shows live progress")
        .accessibilityAddTraits(.isButton)
    }
}

/// One meal: slot and time, the dishes, M's note, and who's eating.
private struct MealCard: View {
    let meal: DayMeal
    let members: [Member]

    private var dishes: [String] { meal.dishes }

    private var eaters: [Member] {
        members.filter { meal.eaters.contains($0.id) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(meal.slot.label, systemImage: meal.slot.symbol)
                    .font(.headlineRounded)
                Spacer()
                Text(meal.time)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(dishes.joined(separator: ", "))
                .font(.titleSerif)
                .fixedSize(horizontal: false, vertical: true)

            if let note = meal.note {
                Label(note, systemImage: "checkmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .labelStyle(NoteLabelStyle())
            }

            Divider()

            HStack(spacing: 10) {
                EaterCircles(members: eaters)
                Text(eatersText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
        .card(padding: 18)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var eatersText: String {
        let names = eaters.map(\.name)
        return names.count == members.count ? "Everyone" : ListFormatter.localizedString(byJoining: names)
    }

    private var accessibilityText: String {
        var parts = ["\(meal.slot.label) at \(meal.time)", dishes.joined(separator: ", ")]
        if let note = meal.note { parts.append(note) }
        parts.append("Eating: \(eatersText)")
        return parts.joined(separator: ". ")
    }
}

/// Overlapping initials of who's eating, plus a "+N" for guests.
private struct EaterCircles: View {
    let members: [Member]

    var body: some View {
        HStack(spacing: -8) {
            ForEach(members) { member in
                Text(String(member.name.prefix(1)))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.pastel(for: member.name).ink)
                    .frame(width: 28, height: 28)
                    .background(Theme.pastel(for: member.name).fill, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.surface, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Small green tick before M's note.
private struct NoteLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            configuration.icon.foregroundStyle(Theme.live)
            configuration.title
        }
    }
}
