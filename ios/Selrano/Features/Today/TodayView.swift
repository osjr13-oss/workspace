import SwiftUI
import UserNotifications

struct TodayView: View {
    @Environment(Session.self) private var session
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var today: TodayData?
    @State private var todayFailed = false
    @State private var threads: [ChatThread]?
    @State private var notes: [Note]?
    @State private var now = Date()
    @State private var choices = DayChoices()
    @State private var briefing = false
    @State private var editing = false
    @State private var activity = ""
    @State private var duration = 30
    @State private var reminder = false
    @State private var reminderIssue = false
    @State private var requestID = UUID()

    private var blocks: [DailyAgenda.Block] {
        today.map { DailyAgenda.plan($0, choices: choices, now: now) } ?? []
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    hero
                    VStack(alignment: .leading, spacing: 22) {
                        summary
                        agenda
                        moneyCard
                        memoriesCard
                        notesCard
                        chatsCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .refreshable { await load() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Note.self) { NoteEditorView(note: $0) {} }
            .task {
                await load()
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(60)) } catch { break }
                    guard phase == .active else { continue }
                    if DailyAgenda.stamp(now) != DailyAgenda.stamp(Date()) ||
                        DailyAgenda.clock.component(.hour, from: now) != DailyAgenda.clock.component(.hour, from: Date()) {
                        await load()
                    }
                }
            }
            .onChange(of: phase) { _, value in
                if value == .active && Date().timeIntervalSince(now) > 60 { Task { await load() } }
            }
            .sheet(isPresented: $briefing) { briefingSheet }
            .sheet(isPresented: $editing) { planSheet }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Image("Mark").resizable().scaledToFit().frame(width: 29, height: 28)
                Text("Selrano").font(Theme.display(24))
                Spacer()
                Button { briefing = true } label: {
                    Image(systemName: reminder ? "bell.fill" : "bell").frame(width: 44, height: 44)
                }.accessibilityLabel("Briefing and reminders")
            }
            Text(now, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.subheadline)
            Text(Format.greeting(name: session.firstName, now: now))
                .font(Theme.display(33)).minimumScaleFactor(0.85)
            Group {
                if let first = blocks.first(where: { $0.task == nil }) {
                    Text("On your calendar: \(first.title)").lineLimit(2)
                } else if choices.light {
                    Text("Flexible activities are paused for today.")
                } else if today?.calendar.status == "ready" {
                    Text("No more calendar events today.")
                }
            }
            // Wrap before the sun or moon at the right edge of the sky.
            .padding(.trailing, 76)
        }
        .environment(\.timeZone, Format.easternTime)
        .foregroundStyle(Theme.accent)
        .padding(.horizontal, 22).padding(.bottom, 94)
        .background(DayLandscape(hour: DailyAgenda.clock.component(.hour, from: now)).ignoresSafeArea(edges: .top))
        .padding(.bottom, -55)
    }

    private var mailSummary: String {
        guard let inbox = today?.mail?.data else {
            switch today?.mail?.status {
            case "not_connected": return "Connect Google to include recent emails in your briefing."
            case "error": return "Mail couldn’t refresh. Pull down to try again."
            default: return "Email highlights are unavailable."
            }
        }
        guard let first = inbox.messages.first else { return "No recent messages matched your inbox filters." }
        return "From your inbox: " + first.subject
    }

    private var summary: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: DailyAgenda.clock.component(.hour, from: now) < 12 ? "Morning briefing" : "Daily briefing", systemImage: "sun.horizon")
                if today != nil {
                    Text(mailSummary).font(.subheadline).foregroundStyle(Theme.inkSoft).lineLimit(3)
                    if let money = today?.money.data, money.hasTransactions {
                        Text("\(Format.money(money.thisMonth)) spent this month.").font(.subheadline)
                    }
                    Button { briefing = true } label: {
                        Label("Read briefing", systemImage: "arrow.right").font(.subheadline.weight(.semibold))
                    }
                } else if todayFailed { couldNotLoad } else { SkeletonLines(count: 2) }
            }
        }
    }

    private var briefingSheet: some View {
        NavigationStack {
            List {
                if let inbox = today?.mail?.data {
                    Section("Recent mail") {
                        Text("Checked \(inbox.checked) \(inbox.partial ? "of the latest" : "matching") messages from the past 24 hours. Promotions and social mail excluded.").font(.footnote)
                        ForEach(inbox.messages) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.subject).font(.headline)
                                Text(item.sender).foregroundStyle(Theme.muted).font(.subheadline)
                                if let url = URL(string: "https://mail.google.com/mail/u/0/#all/" + item.id) {
                                    Link("Open in Gmail", destination: url)
                                }
                            }
                        }
                    }
                } else { Text(mailSummary) }
                Section("Agenda") {
                    if blocks.isEmpty {
                        Text(today?.calendar.status == "ready" ? "Nothing else is planned for today." : "Your calendar is not available right now.")
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(blocks) { block in blockRow(block) }
                }
                Section("Morning reminder") {
                    Button(reminder ? "Turn off 6 AM reminder" : "Remind me at 6 AM") {
                        Task { await changeReminder() }
                    }
                    Text("A private daily prompt at 6 AM Eastern. Open Today to refresh your briefing.").font(.footnote)
                    if reminderIssue { Text("Allow notifications in iPhone Settings and try again.").foregroundStyle(Theme.critical) }
                }
            }
            .navigationTitle("Your briefing")
            .toolbar { Button("Done") { briefing = false } }
        }
    }

    private func changeReminder() async {
        let center = UNUserNotificationCenter.current()
        let identifier = "selrano.morning"
        reminderIssue = false
        if reminder {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            reminder = false
            return
        }
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else { reminderIssue = true; return }
            let content = UNMutableNotificationContent()
            content.title = "Good morning"
            content.body = "Open Selrano to review your day."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(timeZone: Format.easternTime, hour: 6, minute: 0), repeats: true)
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
            reminder = true
        } catch { reminderIssue = true }
    }

    private var agenda: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Your day").font(Theme.display(27))
                Spacer()
                Button("Adjust plan") { editing = true }.font(.subheadline.weight(.medium))
                    .disabled(today == nil || session.me == nil)
            }
            if let today {
                if today.calendar.status != "ready" {
                    Text("I need your calendar to suggest times.").font(.subheadline)
                    if today.calendar.status == "not_connected" {
                        Button("Connect Google on selrano.com") { openURL(AppConfig.baseURL.appending(path: "/settings")) }
                    }
                } else if blocks.isEmpty {
                    Text("Add an activity and I’ll find time for it.").font(.subheadline).foregroundStyle(Theme.muted)
                }
                ForEach(blocks) { block in
                    if let task = block.task {
                        Menu {
                            Button(choices.finished.contains(task.id) ? "Mark unfinished" : "Mark complete") {
                                if !choices.finished.insert(task.id).inserted { choices.finished.remove(task.id) }
                                save()
                            }
                            if let date = block.start {
                                Button("Move at least 30 minutes later") {
                                    choices.later[task.id] = date.addingTimeInterval(1800)
                                    save()
                                }
                            }
                            if choices.later[task.id] != nil {
                                Button("Find earliest time") { choices.later[task.id] = nil; choices.scheduled[task.id] = nil; save() }
                            }
                            if task.id != "inbox" {
                                Button("Remove from today", role: .destructive) {
                                    choices.tasks.removeAll { $0.id == task.id }
                                    save()
                                }
                            }
                        } label: { blockRow(block) }
                    } else { blockRow(block) }
                }
            }
        }
    }

    private func blockRow(_ block: DailyAgenda.Block) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(block.detail == "All day" ? "All day" : block.start.map { Format.time($0.ISO8601Format()) } ?? "Later")
                .font(.footnote.monospacedDigit()).frame(minWidth: 69, alignment: .leading)
            Image(systemName: block.task == nil ? "circle.fill" : "circle").font(.caption2).foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 4) {
                Text(block.title).font(.body.weight(.medium))
                Text(block.detail).font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            if block.task != nil { Image(systemName: "ellipsis").font(.footnote) }
        }.foregroundStyle(Theme.ink).multilineTextAlignment(.leading).padding(.vertical, 4)
    }

    private var planSheet: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Give me a lighter day", isOn: $choices.light)
                        .onChange(of: choices.light) { _, _ in save() }
                } footer: {
                    Text("Pause suggested activities. Calendar events stay in place.")
                }
                Section("Find time today") {
                    TextField("What would you like to do?", text: $activity, axis: .vertical)
                    Picker("Duration", selection: $duration) {
                        ForEach([15, 30, 45, 60, 90], id: \.self) { minutes in Text("\(minutes) min").tag(minutes) }
                    }
                    Button("Add to today") {
                        let title = Format.clean(activity.trimmingCharacters(in: .whitespacesAndNewlines))
                        choices.tasks.append(DayTask(id: UUID().uuidString, title: title, minutes: duration))
                        activity = ""
                        save()
                        editing = false
                    }.disabled(activity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                if let memories = today?.memories.data?.memories, !memories.isEmpty {
                    Section("Start from a pinned memory") {
                        ForEach(memories) { memory in
                            Button(memory.content) { activity = memory.content }
                        }
                    }
                }
                Text("Suggestions use 8 AM to 9 PM Eastern and leave room around events. Today’s edits stay on this iPhone and never change Google Calendar.")
                    .font(.footnote)
            }
            .navigationTitle("Adjust plan")
            .toolbar { Button("Done") { editing = false } }
        }
    }

    private var storeKey: String? { session.me.map { "today." + $0.id } }

    private struct Saved: Codable {
        let day: String
        let choices: DayChoices
    }

    private func save() {
        if DailyAgenda.stamp(now) == DailyAgenda.stamp(Date()) { now = Date() }
        if today?.calendar.status == "ready" {
            var scheduled: [String: Date] = [:]
            for block in blocks {
                if let task = block.task, let start = block.start { scheduled[task.id] = start }
            }
            choices.scheduled = scheduled
        }
        guard let storeKey, let data = try? JSONEncoder().encode(Saved(day: DailyAgenda.stamp(now), choices: choices)) else { return }
        Keychain.save(data, account: storeKey)
    }

    private func load() async {
        let id = UUID()
        requestID = id
        async let todayResult: TodayData? = try? session.api.get("/api/today?briefing=1")
        async let threadResult: [ChatThread]? = try? session.api.rows("chat_threads", query: "select=*&temporary=eq.false&order=updated_at.desc&limit=4")
        async let noteResult: [Note]? = try? session.api.rows("notes", query: "select=*&order=updated_at.desc&limit=3")
        let (t, c, n) = await (todayResult, threadResult, noteResult)
        guard id == requestID, !Task.isCancelled else { return }
        now = Date()
        if let storeKey, let bytes = Keychain.load(account: storeKey),
           let saved = try? JSONDecoder().decode(Saved.self, from: bytes), saved.day == DailyAgenda.stamp(now) {
            choices = saved.choices
        } else { choices = DayChoices() }
        today = t
        todayFailed = t == nil
        if t != nil { save() }
        threads = c ?? threads ?? []
        notes = n ?? notes ?? []
        reminder = await UNUserNotificationCenter.current().pendingNotificationRequests().contains { $0.identifier == "selrano.morning" }
    }

    private var chatsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(title: "Pick up where you left off", systemImage: "bubble.left")
                if let threads {
                    if threads.isEmpty {
                        Text("Your conversations will show up here.").font(.system(size: 14)).foregroundStyle(Theme.inkSoft)
                    }
                    ForEach(threads.prefix(4)) { thread in
                        Button { router.openChat(thread) } label: {
                            row(icon: "bubble.left", title: Format.clean(thread.title), detail: Format.relative(thread.updated_at))
                        }
                        .buttonStyle(PressableStyle())
                    }
                } else {
                    SkeletonLines(count: 3)
                }
            }
        }
    }

    @ViewBuilder
    private var moneyCard: some View {
        if today?.money.status != "unavailable" {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    CardHeader(title: "This month", systemImage: "wallet.bifold") {
                        if today?.money.status == "ready" {
                            Button("Money") { router.tab = .money }.font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.muted)
                        }
                    }
                    if let section = today?.money {
                        switch section.status {
                        case "ready":
                            if let money = section.data, money.hasTransactions {
                                MoneySnapshot(money: money)
                            } else {
                                Text("No transactions synced yet. Open Money to refresh.").font(.system(size: 14)).foregroundStyle(Theme.inkSoft)
                            }
                        case "not_connected":
                            EmptyNote(text: "Connect a bank to see this month's spending here. Read only: Selrano never moves money.", actionTitle: "Connect on selrano.com") {
                                openURL(AppConfig.baseURL.appending(path: "/money"))
                            }
                        default:
                            couldNotLoad
                        }
                    } else if todayFailed {
                        couldNotLoad
                    } else {
                        SkeletonLines(count: 3)
                    }
                }
            }
        }
    }

    private var notesCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(title: "Notes", systemImage: "book.closed") {
                    Button("All notes") { router.tab = .notes }.font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.muted)
                }
                if let notes {
                    if notes.isEmpty {
                        Text("Notes you write, or ask Selrano to save, land here.").font(.system(size: 14)).foregroundStyle(Theme.inkSoft)
                    }
                    ForEach(notes) { note in
                        NavigationLink(value: note) {
                            row(icon: "book.closed", title: Format.clean(note.title), detail: Format.relative(note.updated_at))
                        }
                        .buttonStyle(PressableStyle())
                    }
                } else {
                    SkeletonLines(count: 2)
                }
            }
        }
    }

    @ViewBuilder
    private var memoriesCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(title: "Pinned memories", systemImage: "pin")
                if let section = today?.memories {
                    let memories = section.data?.memories ?? []
                    if memories.isEmpty {
                        Text("Pin what Selrano should always keep in mind, or say \"remember that...\" in any chat.").font(.system(size: 14)).foregroundStyle(Theme.inkSoft)
                    }
                    ForEach(memories) { memory in
                        Text(memory.content)
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.inkSoft)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.paperRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                } else if todayFailed {
                    couldNotLoad
                } else {
                    SkeletonLines(count: 2)
                }
            }
        }
    }

    private func row(icon: String, title: String, detail: String, detailColor: Color = Theme.muted) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 14)).foregroundStyle(Theme.muted).frame(width: 18)
            Text(title.isEmpty ? "Untitled" : title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(detail).font(.system(size: 13, weight: .medium)).foregroundStyle(detailColor)
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.borderStrong)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var couldNotLoad: some View {
        Text("Could not load this right now. Pull down to try again.").font(.system(size: 14)).foregroundStyle(Theme.muted)
    }

}

struct MoneySnapshot: View {
    let money: TodayMoney
    @State private var grown = false

    var body: some View {
        let difference = money.thisMonth - money.lastMonthSameDay
        let comparison = money.lastMonthSameDay <= 0 ? "Spent so far this month."
            : abs(difference) < 1 ? "About the same as this point last month."
            : "\(Format.money(abs(difference))) \(difference > 0 ? "more" : "less") than this point last month."
        let top = max(money.categories.first?.total ?? 1, 1)
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Format.money(money.thisMonth))
                    .font(Theme.display(38))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                Text(comparison).font(.system(size: 14)).foregroundStyle(Theme.inkSoft)
            }
            ForEach(Array(money.categories.enumerated()), id: \.offset) { index, category in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(category.label).font(.system(size: 14, weight: .medium))
                        Spacer()
                        Text(Format.money(category.total)).font(.system(size: 14)).monospacedDigit().foregroundStyle(Theme.inkSoft)
                    }
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.accentSoft)
                            Capsule().fill(Theme.accent)
                                .frame(width: grown ? max(6, proxy.size.width * category.total / top) : 0)
                                .animation(.spring(duration: 0.8).delay(0.15 + Double(index) * 0.08), value: grown)
                        }
                    }
                    .frame(height: 6)
                }
            }
        }
        .onAppear { grown = true }
    }
}

private struct DayLandscape: View {
    let hour: Int

    private var colors: [Color] {
        switch hour {
        case 5..<10: return [0xCADDEA, 0xF8EEDD, 0xF4C797].map { Color(hex: $0) }
        case 10..<17: return [0xBDDBF3, 0xE3EEF5, 0xF6F3EC].map { Color(hex: $0) }
        case 17..<20: return [0xE2DCE2, 0xFFE1BE, 0xE69573].map { Color(hex: $0) }
        default: return [0xDBE0EC, 0xC0CDE1, 0x344970].map { Color(hex: $0) }
        }
    }

    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            let night = hour < 5 || hour >= 20
            let radius = min(width * 0.07, 28)
            let x = width * 0.84
            let y = height - 101
            let disk = CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
            context.fill(Path(ellipseIn: disk), with: .color(night ? .white : Color(hex: 0xFFF8DD)))
            if night {
                // Stars stay in the open band right of the date and below the bell, so the
                // greeting and summary lines are left clear. The canvas starts below the status bar.
                let top = CGFloat(40), bottom = CGFloat(74)
                for index in 0..<14 {
                    let px = width * (0.48 + 0.48 * CGFloat(index * 71 % 101) / 101)
                    let py = top + (bottom - top) * CGFloat(index * 37 % 53) / 53
                    let size: CGFloat = index % 4 == 0 ? 2.4 : 1.6
                    context.fill(Path(ellipseIn: CGRect(x: px, y: py, width: size, height: size)), with: .color(.white.opacity(0.85)))
                }
            }
            for layer in 0..<5 {
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: height))
                let d = CGFloat(layer)
                for px in stride(from: CGFloat.zero, through: width + 2, by: 2) {
                    let a = px / width * 390
                    let wave = 10 * sin(a / 61 + d) + 5 * sin(a / 19 + d) + 1.6 * sin(a / 4 + d)
                    let edge = height - 76 + d * 11 - max(0, a - 265) * 0.21
                    ridge.addLine(to: CGPoint(x: px, y: edge + wave))
                }
                ridge.addLine(to: CGPoint(x: width, y: height))
                ridge.closeSubpath()
                context.fill(ridge, with: .color(Theme.accent.opacity(0.15 + Double(layer) * 0.11)))
            }
        }
        .background(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}
