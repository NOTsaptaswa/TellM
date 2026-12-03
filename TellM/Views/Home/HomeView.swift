import SwiftUI

/// Home: everything M is handling, at a glance: tomorrow's menu waiting for
/// review, today's meals and the cook, the fridge, groceries, the week, and
/// who M cooks for. The main flow starts from the "Tomorrow's menu" card;
/// "Tell M" is for anything else.
struct HomeView: View {
    @State private var today: TodayViewModel
    /// Owned here so the conversation survives closing and reopening the sheet.
    @State private var chat: TellMViewModel
    /// Owned here so the Home card and the review sheet share one state.
    @State private var menu: MenuReviewViewModel
    @State private var showsChat = false
    @State private var showsMenu = false
    @State private var progressPlan: PlanID?
    @State private var path: [HomeRoute] = []
    /// True once the page is scrolled, to fade in the glass haze at the top.
    @State private var isScrolled = false
    /// Space under the content for the floating Tell M button, which grows with text size.
    @ScaledMetric(relativeTo: .body) private var bottomRoom: CGFloat = 100

    /// Launch hand-off from the splash: the splash's logo glides into this
    /// header's logo (shared `logoNamespace`), then the page rises in.
    private let logoNamespace: Namespace.ID?
    /// Hidden while the splash's logo is still flying here.
    private let hidesLogo: Bool
    /// False while the splash covers Home; flipping it rises the page in.
    private let isRevealed: Bool

    init(today: TodayViewModel, chat: TellMViewModel, menu: MenuReviewViewModel,
         logoNamespace: Namespace.ID? = nil, hidesLogo: Bool = false, isRevealed: Bool = true) {
        _today = State(initialValue: today)
        _chat = State(initialValue: chat)
        _menu = State(initialValue: menu)
        self.logoNamespace = logoNamespace
        self.hidesLogo = hidesLogo
        self.isRevealed = isRevealed
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    content
                }
                .padding(.bottom, bottomRoom) // So the floating button never covers content.
                // Watches how far the content has scrolled.
                .onGeometryChange(for: Bool.self) { geometry in
                    geometry.frame(in: .named("homeScroll")).minY < -4
                } action: { scrolled in
                    withAnimation(.easeOut(duration: 0.2)) { isScrolled = scrolled }
                }
            }
            .coordinateSpace(.named("homeScroll"))
            .refreshable { await today.refresh() }
            .background(PageBackground())
            .toolbar(.hidden, for: .navigationBar)
            // Frosted glass haze under the status bar, fading in once you scroll.
            .overlay(alignment: .top) {
                GlassHaze()
                    .opacity(isScrolled ? 1 : 0)
            }
            // Only on Home: the one place to start asking M for something.
            .overlay(alignment: .bottomTrailing) {
                TellMButton { showsChat = true }
                    .riseIn(isRevealed, order: 2)
                    .padding(.trailing, 20)
                    .padding(.bottom, 12)
            }
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .household:
                    HouseholdView(viewModel: today)
                case .householdRules:
                    HouseholdView(viewModel: today, showsRules: true)
                case .day(let id):
                    DayView(dayID: id, viewModel: today,
                            openReview: { showsMenu = true },
                            openProgress: { progressPlan = PlanID(id: $0) })
                }
            }
        }
        .task {
            async let todayLoad: Void = today.loadIfNeeded()
            async let menuLoad: Void = menu.loadIfNeeded()
            _ = await (todayLoad, menuLoad)
        }
        // Its own full screen, sliding up from the bottom: a focused task.
        .fullScreenCover(isPresented: $showsMenu) {
            MenuSheet(viewModel: menu, members: today.members) { showsMenu = false }
        }
        .sheet(isPresented: $showsChat) {
            ChatSheet(chat: chat) { showsChat = false }
        }
        .sheet(item: $progressPlan) { plan in
            ProgressSheet(planID: plan.id)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Slim top row: M's logo and the profile, like Health's top bar.
            HStack {
                MLogoShape()
                    .fill(Theme.ink)
                    .frame(width: 52, height: 52 / MLogoShape.aspectRatio)
                    // Where the splash's logo lands.
                    .matchedLogo(in: logoNamespace, isSource: true)
                    .opacity(hidesLogo ? 0 : 1)
                    .accessibilityLabel("M")
                Spacer()
                if let me = today.members.first {
                    ProfileButton(name: me.name) { path.append(.household) }
                        .riseIn(isRevealed, order: 0)
                }
            }

            // Date over a medium serif greeting, sized to read as one block.
            VStack(alignment: .leading, spacing: 2) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(today.greeting())
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.85)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .riseIn(isRevealed, order: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    // MARK: - Content

    /// Loading, error and empty states all stay inside this area.
    @ViewBuilder
    private var content: some View {
        switch today.state {
        case .loading:
            VStack(spacing: 16) {
                TodayCard(snapshot: .placeholder)
                KitchenTiles(pantry: TodaySnapshot.placeholder.pantry,
                             groceries: TodaySnapshot.placeholder.groceries)
            }
            .redacted(reason: .placeholder)
            .padding(.horizontal, 20)
            .riseIn(isRevealed, order: 1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Loading your kitchen")
        case .failed(let error):
            ErrorBanner(error: error) { Task { await today.load() } }
                .padding(.horizontal, 20)
        case .loaded(let snapshot), .empty(let snapshot):
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    if let error = today.refreshError {
                        ErrorBanner(title: "Couldn't refresh",
                                    message: "Showing what we had. \(error.message)",
                                    symbol: error.symbol,
                                    actionTitle: "Dismiss") { today.dismissRefreshError() }
                    }
                    TomorrowMenuCard(viewModel: menu) {
                        if let plan = menu.lockedPlan {
                            progressPlan = PlanID(id: plan.id)
                        } else {
                            showsMenu = true
                        }
                    }
                    // Re-checked every minute, so the card moves from breakfast
                    // to lunch to dinner as the day goes on.
                    TimelineView(.everyMinute) { context in
                        TodayCard(snapshot: snapshot.live(at: context.date))
                    }
                }
                .padding(.horizontal, 20)
                .animation(.snappy, value: menu.isLocked)
                .riseIn(isRevealed, order: 1)

                VStack(alignment: .leading, spacing: 12) {
                    HomeSectionTitle(text: "Kitchen")
                    KitchenTiles(pantry: snapshot.pantry, groceries: snapshot.groceries)
                }
                .padding(.horizontal, 20)
                .riseIn(isRevealed, order: 2)

                weekStrip(snapshot)
                    .riseIn(isRevealed, order: 3)

            }
        }
    }

    // MARK: - This week

    private func weekStrip(_ snapshot: TodaySnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionTitle(text: "This week")
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(today.week(from: snapshot)) { day in
                        DayBox(day: day) {
                            // Tomorrow's box is a shortcut into the review itself.
                            if day.status == .review { showsMenu = true } else { path.append(.day(day.id)) }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }

            // Tapping the rule goes to where it can be turned off.
            ForEach(today.learnedRules, id: \.self) { rule in
                Button { path.append(.householdRules) } label: {
                    MetaPill(text: "M now \(rule.prefix(1).lowercased() + rule.dropFirst())",
                             symbol: "sparkles")
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens Household, where you can turn this off")
                .padding(.horizontal, 20)
            }
        }
        .animation(.snappy, value: today.lockedPlans.count)
        .animation(.snappy, value: today.learnedRules)
    }
}

enum HomeRoute: Hashable {
    case household
    /// Household, scrolled to "What M handles for you".
    case householdRules
    case day(Int)
}

/// Large rounded section title, like Apple's Health and Fitness apps.
private struct HomeSectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.title3, design: .rounded, weight: .bold))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Identifies which locked plan the progress sheet shows.
private struct PlanID: Identifiable {
    let id: String
}

// MARK: - Pieces

/// One day of the week as a box, styled by where it is in M's cycle:
/// today is dark, tomorrow waits for review, locked days are lavender,
/// and M's drafts further ahead are quiet with a dashed edge.
private struct DayBox: View {
    let day: TodayViewModel.WeekDay
    let open: () -> Void
    /// The box grows with the text size, so nothing is cut off at large sizes.
    @ScaledMetric(relativeTo: .title) private var width: CGFloat = 92
    @ScaledMetric(relativeTo: .title) private var height: CGFloat = 118

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                Text(day.isToday ? "Today" : day.date.formatted(.dateTime.weekday(.abbreviated)))
                    .font(.eyebrow)
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .opacity(0.7)
                Text(day.date.formatted(.dateTime.day()))
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .opacity(day.status == .draft ? 0.55 : 1)
                Spacer(minLength: 8)
                statusLabel
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(foreground)
            .padding(12)
            .frame(width: width, height: height, alignment: .topLeading)
            .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(border)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint(day.status == .review ? "Opens tomorrow's menu to review" : "Shows the day's meals")
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var statusLabel: some View {
        switch day.status {
        case .today:
            HStack(spacing: 5) {
                Circle().fill(Theme.live).frame(width: 7, height: 7)
                Text("Live")
            }
        case .review:
            Text("Review")
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .foregroundStyle(Theme.onLavender)
                .background(Theme.lavender, in: Capsule())
        case .locked:
            Label("Locked", systemImage: "checkmark.seal.fill")
                .labelStyle(TightLabelStyle())
        case .autoApproved:
            Label("Auto", systemImage: "sparkles")
                .labelStyle(TightLabelStyle())
                .foregroundStyle(Theme.lavenderInk)
        case .draft:
            Text("Draft")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var border: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        switch day.status {
        case .today, .locked:
            EmptyView()
        case .review:
            shape.strokeBorder(Theme.lavender, lineWidth: 1.5)
        case .autoApproved:
            shape.strokeBorder(Theme.border)
        case .draft:
            shape.strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
    }

    private var foreground: Color {
        switch day.status {
        case .today: .white
        case .locked: Theme.onLavender
        case .review, .draft, .autoApproved: Theme.ink
        }
    }

    private var background: AnyShapeStyle {
        switch day.status {
        case .today: AnyShapeStyle(Theme.hero)
        case .locked: AnyShapeStyle(Theme.lavender)
        case .review, .autoApproved: AnyShapeStyle(Theme.surface)
        case .draft: AnyShapeStyle(Theme.surface.opacity(0.5))
        }
    }

    private var accessibilityText: String {
        let date = day.date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        switch day.status {
        case .today:
            return "Today, \(date). Being cooked now."
        case .review:
            return "Tomorrow, \(date). Menu ready for your review."
        case .locked:
            guard let plan = day.plan else { return "\(date). Menu locked." }
            return "\(date). Menu locked. \(plan.completedCount) of \(plan.steps.count) steps done."
        case .autoApproved:
            return "\(date). M will approve this menu automatically."
        case .draft:
            return "\(date). M's draft. You'll review it the evening before."
        }
    }
}

/// Icon and title close together, for small status labels.
private struct TightLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}

/// The small floating entry point to the whole flow.
private struct TellMButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                MAvatar(size: 30)
                Text("Tell M").font(.headlineRounded)
            }
            .foregroundStyle(Theme.onInk)
            .padding(.leading, 7)
            .padding(.trailing, 18)
            .padding(.vertical, 7)
            .background(Theme.ink, in: Capsule())
            .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tell M")
        .accessibilityHint("Opens a chat with M")
    }
}

/// Liquid-glass style haze: a blur under the status bar that fades out
/// downwards, so scrolled content softens instead of hitting a hard edge.
private struct GlassHaze: View {
    var body: some View {
        GeometryReader { geometry in
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Theme.pageTop.opacity(0.35))
                .mask(
                    LinearGradient(stops: [.init(color: .black, location: 0),
                                           .init(color: .black, location: 0.55),
                                           .init(color: .clear, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .frame(height: geometry.safeAreaInsets.top + 36)
                .ignoresSafeArea(edges: .top)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Apple Health-style page background: a lilac wash at the top that fades
/// into the plain page colour.
private struct PageBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.pageBase
            // Solid through the status bar (so its strip blends), then fades.
            LinearGradient(stops: [.init(color: Theme.pageTop, location: 0),
                                   .init(color: Theme.pageTop, location: 0.14),
                                   .init(color: Theme.pageTop.opacity(0), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 480)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// The profile circle, top right. Opens the household (like Health's profile).
private struct ProfileButton: View {
    let name: String
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            let colors = Theme.pastel(for: name)
            Text(String(name.prefix(1)))
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(colors.ink)
                .frame(width: 40, height: 40)
                .background(colors.fill, in: Circle())
                .overlay(Circle().strokeBorder(Theme.surface, lineWidth: 2))
                .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), your household")
        .accessibilityHint("Shows who M cooks for")
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    return HomeView(today: TodayViewModel(service: environment.service, planStore: environment.planStore),
                    chat: TellMViewModel(service: environment.service),
                    menu: MenuReviewViewModel(service: environment.service, planStore: environment.planStore))
        .previewEnvironment(environment)
}
