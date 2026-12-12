import Testing
@testable import Selrano

struct ChatStreamTests {
    @Test func parsesEveryEventTheServerSends() {
        #expect(ChatStreamEvent.parse(#"{"type":"start","threadId":"t1","questionId":"q1","startedAt":"2026-11-21T00:00:00Z"}"#) == .start(threadId: "t1", questionId: "q1", startedAt: "2026-11-21T00:00:00Z"))
        #expect(ChatStreamEvent.parse(#"{"type":"status","label":"Searching the web"}"#) == .status("Searching the web"))
        #expect(ChatStreamEvent.parse(#"{"type":"status","label":null}"#) == .status(nil))
        #expect(ChatStreamEvent.parse(#"{"type":"text","text":"Hello"}"#) == .text("Hello"))
        #expect(ChatStreamEvent.parse(#"{"type":"action","kind":"note","label":"Note created"}"#) == .action(kind: "note", label: "Note created"))
        #expect(ChatStreamEvent.parse(#"{"type":"error","error":"Busy","restore":true}"#) == .error("Busy"))
        #expect(ChatStreamEvent.parse(#"{"type":"model","provider":"openai","model":"x"}"#) == .other)
        #expect(ChatStreamEvent.parse("not json") == nil)
        #expect(ChatStreamEvent.parse("") == nil)
    }

    @Test func activePathFollowsActiveLeafWithoutShowingOldVersions() {
        let rows = [
            ChatMessage(id: "u1", parent_id: nil, role: "user", content: "First question", created_at: "2026-11-21T00:00:01Z"),
            ChatMessage(id: "a1", parent_id: "u1", role: "assistant", content: "Old answer", created_at: "2026-11-21T00:00:02Z"),
            ChatMessage(id: "a2", parent_id: "u1", role: "assistant", content: "Better answer", created_at: "2026-11-21T00:00:03Z")
        ]
        let path = ChatTree.activePath(rows, leafId: "a2")
        #expect(path.map(\.id) == ["u1", "a2"])
    }
}

struct MarkdownTests {
    @Test func splitsRepliesIntoBlocks() {
        let blocks = MarkdownBlock.parse("""
        ## Plan
        First line
        continues here.

        - one
          - nested
        1. step

        | A | B |
        |---|---|
        | 1 | 2 |
        ```
        code
        ```
        """)
        #expect(blocks == [
            .heading(level: 2, text: "Plan"),
            .paragraph("First line continues here."),
            .bullet("one", depth: 0),
            .bullet("nested", depth: 1),
            .numbered(1, "step"),
            .table([["A", "B"], ["1", "2"]]),
            .code("code")
        ])
    }
}

struct FormatTests {
    @Test func removesEmDashes() {
        #expect(Format.clean("a\u{2014}b") == "a-b")
    }

    @Test func readsDatabaseTimestamps() {
        #expect(Format.date("2026-11-20T15:04:05.123456+00:00") != nil)
        #expect(Format.date("2026-11-20T15:04:05Z") != nil)
    }
}

@MainActor
struct DailyAgendaTests {
    private func sample(_ status: String = "ready", allDay: Bool = false) -> TodayData {
        let shift = CalendarEvent(id: "shift", title: "Work",
            start: allDay ? "2026-12-12" : "2026-12-12T07:00:00-05:00",
            end: allDay ? "2026-12-13" : "2026-12-12T15:00:00-05:00",
            allDay: allDay, location: nil, link: nil)
        return TodayData(mail: nil, calendar: .init(status: status, data: .init(events: [shift])),
                         money: .init(status: "unavailable", data: nil), memories: .init(status: "ready", data: .init(memories: [])))
    }

    @Test func buffersAndChanges() {
        let now = Format.date("2026-12-12T06:12:00-05:00")!
        var plan = DayChoices(tasks: [.init(id: "a", title: "Lunch", minutes: 45), .init(id: "b", title: "Practice", minutes: 30)])
        let first = DailyAgenda.plan(sample(), choices: plan, now: now)
        #expect(first.count == 3)
        #expect(first[1].start == Format.date("2026-12-12T15:30:00-05:00"))
        #expect(first[2].start == Format.date("2026-12-12T16:30:00-05:00"))
        plan.scheduled["a"] = first[1].start
        let active = DailyAgenda.plan(sample(), choices: plan, now: Format.date("2026-12-12T15:35:00-05:00")!)
        #expect(active.first?.start == first[1].start)
        plan.later["a"] = Format.date("2026-12-12T20:50:00-05:00")
        let delayed = DailyAgenda.plan(sample(), choices: plan, now: now)
        #expect(delayed.last?.start == nil)
        #expect(delayed[1].title == "Practice")
        plan.light = true
        let light = DailyAgenda.plan(sample(), choices: plan, now: now)
        #expect(light[0].start == first[0].start)
        #expect(light.dropFirst().allSatisfy { $0.start == nil })
    }

    @Test func protectsUnknownAndAllDayTime() {
        let now = Format.date("2026-12-12T06:12:00-05:00")!
        let plan = DayChoices(tasks: [.init(id: "a", title: "Practice", minutes: 30)])
        for data in [sample("error"), sample(allDay: true)] {
            let rows = DailyAgenda.plan(data, choices: plan, now: now)
            #expect(rows.last?.start == nil)
        }
        #expect(DailyAgenda.stamp(Format.date("2026-12-13T04:59:00Z")!) == "2026-12-12")
        #expect(DailyAgenda.stamp(Format.date("2026-12-13T05:00:00Z")!) == "2026-12-13")
    }
}
