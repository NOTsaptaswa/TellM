import SwiftUI

// The cards on Home. Each answers one question at a glance:
// Today: "is food happening?" · Fridge: "what's running out?" ·
// Groceries: "what's coming?"

// MARK: - Today

/// Today: a hero for the meal happening now (cooking or next), then the
/// other meals of the day as quiet rows.
struct TodayCard: View {
    let snapshot: TodaySnapshot

    private var hero: DayMeal? { snapshot.currentMeal }
    /// Latest first, so the day reads top-down from now: dinner, lunch, breakfast.
    private var others: [DayMeal] { snapshot.todayMeals.filter { $0.slot != hero?.slot }.reversed() }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let hero {
                HeroMeal(meal: hero, cook: snapshot.cook)
            } else {
                EmptyHero()
            }

            if !others.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(others.enumerated()), id: \.element.id) { index, meal in
                        MealRow(meal: meal)
                        if index < others.count - 1 {
                            Divider().padding(.leading, 60)
                        }
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
        .shadow(color: Theme.heroBottom.opacity(0.18), radius: 20, y: 10)
    }
}

/// The big lavender block: what's cooking, when, and whether the cook is on it.
private struct HeroMeal: View {
    let meal: DayMeal
    let cook: Cook

    private var isCooking: Bool { meal.status == .cooking && cook.status == .cooking }
    /// Late at night: every meal is served.
    private var isDoneForToday: Bool { meal.status == .served }

    /// The status pill's words, also read by VoiceOver.
    private var statusText: String {
        if isCooking { return cook.headline }
        return isDoneForToday ? "All done for today" : "Up next"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Status first: the most important thing is what's happening now.
            HStack(spacing: 8) {
                if !isCooking {
                    Image(systemName: isDoneForToday ? "checkmark.circle.fill" : "clock")
                        .foregroundStyle(isDoneForToday ? Theme.live : Theme.heroBottom)
                }
                Text(statusText)
                    .foregroundStyle(Theme.ink)
                if isCooking {
                    Text("LIVE")
                        .font(.caption2.weight(.heavy))
                        .tracking(1)
                        .foregroundStyle(Theme.live)
                }
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.white, in: Capsule())
            .environment(\.colorScheme, .light)

            VStack(alignment: .leading, spacing: 6) {
                Label("\(meal.slot.label) · \(meal.time)", systemImage: meal.slot.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Text(meal.dishes.joined(separator: ", "))
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 24)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack(alignment: .topTrailing) {
                Theme.hero
                // Sits in the top-right corner, beside the status pill.
                HeroArt()
                    .offset(x: 50, y: -24)
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(statusText)\(isCooking ? ", live" : ""). \(meal.slot.label) at \(meal.time): \(meal.dishes.joined(separator: ", ")).")
    }
}

/// Decorative rings around a pan.
/// The rings come from my Mise app's generated artwork.
private struct HeroArt: View {
    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { ring in
                Circle()
                    .strokeBorder(.white.opacity(0.12 - Double(ring) * 0.03), lineWidth: 1.5)
                    .frame(width: CGFloat(120 + ring * 70), height: CGFloat(120 + ring * 70))
            }
            // The pan sits at the exact centre of the rings.
            Image(systemName: "frying.pan")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(.white.opacity(0.3))
        }
        .accessibilityHidden(true)
    }
}

private struct EmptyHero: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Nothing planned yet")
                .font(.system(.title2, design: .serif, weight: .semibold))
                .foregroundStyle(.white)
            Text("Tap Tell M and M will plan today in seconds.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { ZStack(alignment: .topTrailing) { Theme.hero; HeroArt().offset(x: 60, y: -40) } }
        .clipped()
    }
}

/// One meal: icon, time, dishes, and whether it's served, cooking or next.
private struct MealRow: View {
    let meal: DayMeal

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: meal.slot.symbol)
                .font(.body)
                .foregroundStyle(isCooking ? Theme.live : .secondary)
                .frame(width: 30)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                // One Text, so at large sizes it wraps as a sentence
                // instead of splitting "Breakfast" across lines.
                Text("\(Text(meal.slot.label).fontWeight(.semibold)) \(Text("· \(meal.time)").foregroundStyle(.secondary))")
                    .font(.subheadline)
                Text(meal.dishes.joined(separator: ", "))
                    .font(.body)
                    .foregroundStyle(meal.status == .served ? .secondary : .primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            statusBadge
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(meal.slot.label) at \(meal.time): \(meal.dishes.joined(separator: ", ")). \(statusText)")
    }

    private var isCooking: Bool { meal.status == .cooking }

    private var statusText: String {
        switch meal.status {
        case .served: "Served"
        case .cooking: "Cooking now"
        case .upcoming, nil: "Up next"
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        switch meal.status {
        case .served:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.live.opacity(0.7))
                .accessibilityHidden(true)
        case .cooking:
            Text("Cooking")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.onLive)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Theme.live, in: Capsule())
        case .upcoming, nil:
            Text("Next")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Theme.surfaceMuted, in: Capsule())
        }
    }
}

// MARK: - Kitchen

/// Fridge and groceries side by side, like two iOS widgets. They stack at
/// large text sizes so nothing gets squashed.
struct KitchenTiles: View {
    let pantry: Pantry
    let groceries: GroceryDelivery
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
            FridgeTile(pantry: pantry)
            GroceryTile(delivery: groceries)
        }
        // Both tiles take the height of the taller one.
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// What's running low, with level bars. M restocks on its own.
private struct FridgeTile: View {
    let pantry: Pantry

    /// Lowest first, so what matters is on top.
    private var shown: [PantryItem] {
        Array(pantry.items.sorted { $0.level < $1.level }.prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TileHeader(symbol: "refrigerator", title: "Fridge")

            VStack(alignment: .leading, spacing: 2) {
                Text("\(pantry.lowCount)")
                    .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                Text(pantry.lowCount == 1 ? "item running low" : "items running low")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 8) {
                ForEach(shown) { item in
                    LevelRow(item: item)
                }
            }

            Spacer(minLength: 0)
        }
        .tile()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let low = pantry.items.filter(\.isLow).map(\.name)
        var text = "Fridge. \(pantry.lowCount) items running low"
        if !low.isEmpty { text += ": \(low.joined(separator: ", "))" }
        if let note = pantry.items.first(where: { $0.note != nil }) {
            text += ". \(note.name): \(note.note ?? "")"
        }
        return text + ". M restocks at \(pantry.reorderAt)."
    }
}

private struct LevelRow: View {
    let item: PantryItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.name).font(.caption.weight(.medium))
                Spacer(minLength: 4)
                if let note = item.note {
                    Text(note).font(.caption2.weight(.semibold)).foregroundStyle(Theme.error)
                } else if item.isLow {
                    Text("Low").font(.caption2.weight(.semibold)).foregroundStyle(Theme.error)
                }
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surfaceMuted)
                    Capsule()
                        .fill(item.isLow ? Theme.error : Theme.live)
                        .frame(width: max(6, geometry.size.width * item.level))
                }
            }
            .frame(height: 5)
        }
    }
}

/// The next order M placed, and when it lands.
private struct GroceryTile: View {
    let delivery: GroceryDelivery

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TileHeader(symbol: "bag", title: "Groceries")

            VStack(alignment: .leading, spacing: 2) {
                Text(delivery.arrives)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(delivery.items.count) items · \(delivery.total.rupees)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            // Just the current stage; the full order history isn't needed here.
            MetaPill(text: delivery.stage.label,
                     dot: delivery.stage == .delivered ? Theme.live : Theme.lavender)
        }
        .tile()
        // Decorative bag in the corner fills the tile like an iOS widget.
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "bag.fill")
                .font(.system(size: 64, weight: .regular))
                .foregroundStyle(Theme.pastel(for: "Groceries").ink.opacity(0.12))
                .padding(16)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Groceries. Arriving \(delivery.arrives). \(delivery.items.count) items, \(delivery.total.rupees). Status: \(delivery.stage.label).")
    }
}

private struct TileHeader: View {
    let symbol: String
    let title: String

    var body: some View {
        let colors = Theme.pastel(for: title)
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(colors.ink)
                .frame(width: 30, height: 30)
                .background(colors.fill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            Text(title)
                .font(.headlineRounded)
                .foregroundStyle(Theme.ink)
        }
        .accessibilityHidden(true)
    }
}

private extension View {
    /// Square-ish widget tile.
    func tile() -> some View {
        self
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 230, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 12, y: 4)
    }
}

// MARK: - Tomorrow's menu

/// The way into the main flow. Before review: "Tomorrow's menu is ready".
/// After: a quiet locked row with M's progress. Loading and errors stay inside.
struct TomorrowMenuCard: View {
    let viewModel: MenuReviewViewModel
    let open: () -> Void

    var body: some View {
        Group {
            switch viewModel.loadState {
            case .idle, .loading:
                HStack(spacing: 12) {
                    MAvatar(size: 36)
                    Text("Planning tomorrow's menu…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    ProgressView()
                }
                .card()
                .accessibilityElement(children: .combine)
            case .failed(let error):
                ErrorBanner(title: "Couldn't get tomorrow's menu", message: error.message,
                            symbol: error.symbol, actionTitle: "Try again") {
                    Task { await viewModel.load() }
                }
            case .loaded:
                if let plan = viewModel.lockedPlan {
                    locked(plan)
                } else {
                    ready
                }
            }
        }
    }

    private var ready: some View {
        Button(action: open) {
            AdaptiveStack(spacing: 14) {
                MAvatar(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tomorrow's menu is ready")
                        .font(.headlineRounded)
                        .foregroundStyle(Theme.ink)
                    Text(viewModel.homeSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.lavenderInk)
                }
                Spacer(minLength: 0)
                Text("Review")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.onInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Theme.ink, in: Capsule())
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.lavender.opacity(0.16), in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .strokeBorder(Theme.lavender.opacity(0.4)))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tomorrow's menu is ready. \(viewModel.homeSubtitle).")
        .accessibilityHint("Review tomorrow's meals")
        .accessibilityAddTraits(.isButton)
    }

    private func locked(_ plan: Confirmation) -> some View {
        Button(action: open) {
            AdaptiveStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.live)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tomorrow's menu is locked")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    Text(plan.isComplete ? "All sorted · Lakshmi confirmed"
                         : "M's on it · \(plan.completedCount) of \(plan.steps.count) done")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 14)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tomorrow's menu is locked. \(plan.completedCount) of \(plan.steps.count) steps done.")
        .accessibilityHint("Shows live progress")
        .accessibilityAddTraits(.isButton)
    }
}
