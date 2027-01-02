import XCTest
@testable import Signloom

final class ProgressTests: XCTestCase {
    let now = Date(timeIntervalSince1970:1_780_000_000)
    let calendar = Calendar(identifier:.gregorian)
    let word = Study(.asl,"water")
    func testOneReviewCreditUntilDue() {
        var card=SavedLesson(lesson:word)
        for n in 0..<8 { card.rate(true,at:now.addingTimeInterval(TimeInterval(n)),calendar:calendar) }
        XCTAssertEqual(card.level,1)
        XCTAssertEqual(card.due,calendar.date(byAdding:.day,value:1,to:now))
        for (n,days) in [3,7,14,30,30].enumerated() {
            let next=card.due
            card.rate(true,at:next,calendar:calendar)
            XCTAssertEqual(card.level,min(5,n+2))
            XCTAssertEqual(card.due,calendar.date(byAdding:.day,value:days,to:next))
        }
        let missed=card.due.addingTimeInterval(-100)
        card.rate(false,at:missed,calendar:calendar)
        XCTAssertEqual(card.level,0)
        XCTAssertEqual(card.due,missed)
        card.rate(true,at:missed,calendar:calendar)
        XCTAssertEqual(card.level,1)
    }
    @MainActor
    func testBookmarkDoesNotCreateAScore() {
        let s=Session(storage:.init(url:nil))
        s.markFavorite()
        XCTAssertTrue(s.activeSaved)
        XCTAssertTrue(s.due.isEmpty)
        s.rate(s.active,good:false)
        XCTAssertEqual(s.due.count,1)
        s.markFavorite()
        XCTAssertFalse(s.activeSaved)
        XCTAssertEqual(s.due.count,1)
    }
}

extension ProgressTests {
    @MainActor
    func testUndoAndSeparateLists() throws {
        let s=Session(storage:.init(url:nil))
        let item=s.active
        s.rate(item,good:false,now:now)
        let before=try XCTUnwrap(s.due.first)
        s.rate(item,good:true,now:now.addingTimeInterval(400))
        let credited=try XCTUnwrap(s.scheduled.first)
        s.markFavorite()
        s.undoReview(of:item,previous:before,recorded:credited)
        XCTAssertTrue(s.activeSaved)
        XCTAssertEqual(s.due.first?.lastReview,now)
        s.endSchedule(item)
        XCTAssertTrue(s.scheduled.isEmpty)
        XCTAssertTrue(s.activeSaved)
        s.removeBookmark(item)
        XCTAssertTrue(s.profile.saved.isEmpty)
        s.rate(item,good:true)
        let new=try XCTUnwrap(s.scheduled.first)
        s.undoReview(of:item,previous:before,recorded:credited)
        XCTAssertEqual(s.scheduled.first,new)
        s.undoReview(of:item,previous:nil,recorded:new)
        XCTAssertTrue(s.profile.saved.isEmpty)
    }
    @MainActor
    func testDeviceOnlyRoundTrip() throws {
        let testFolder=URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:testFolder) }
        let file=LocalFile(url:testFolder.appendingPathComponent("test.json"))
        let session=Session(storage:file)
        session.markFavorite()
        session.rate(word,good:false)
        session.rate(Study(.csl,"water"),good:true)
        let copy=Session(storage:file)
        XCTAssertEqual(copy.profile,session.profile)
        XCTAssertEqual(copy.due.map(\.id),[word.id])
        copy.profile.language = .csl
        XCTAssertEqual(copy.scheduled.count,1)
        XCTAssertTrue(copy.due.isEmpty)
        XCTAssertEqual(try testFolder.resourceValues(forKeys:[.isExcludedFromBackupKey]).isExcludedFromBackup,true)
    }
}

extension ProgressTests {
    @MainActor
    func testEveryConversationInBothLanguages() throws {
        let s=Session(storage:.init(url:nil))
        for lang in SignLanguage.allCases {
            s.profile.language=lang
            s.directOnly=true
            let direct=s.path()
            XCTAssertTrue(direct.allSatisfy { !$0.question.coverage(lang).includesSpelling && !$0.response.coverage(lang).includesSpelling })
            XCTAssertEqual(direct.count,lang == .asl ? 83 : 74)
            s.directOnly=false
            let all=s.path()
            XCTAssertEqual(all.count,100)
            XCTAssertTrue(all.allSatisfy { !s.isComplete($0) })
            var next=s.upcoming(in:all)
            var seen=Set<String>()
            XCTAssertEqual(next?.question.id,"turn.16")
            for _ in 0..<100 {
                let current=try XCTUnwrap(next)
                XCTAssertEqual(Dialogue(current.response,language:lang),current)
                XCTAssertTrue(seen.insert(current.id).inserted)
                s.complete(current)
                next=s.upcoming(in:all,after:current)
            }
            XCTAssertEqual(seen.count,100)
            XCTAssertNil(next)
            s.complete(all[14],false)
            XCTAssertEqual(s.upcoming(in:all),all[14])
        }
        XCTAssertEqual(s.profile.completed.count,198)
    }
}

extension ProgressTests {
    func testTemporaryConversation() throws {
        var pad = TalkPad()
        pad.message = "   \n"
        XCTAssertNil(pad.show())
        for i in 0..<20 {
            pad.message = "  \(i)  "
            let shown=try XCTUnwrap(pad.show())
            XCTAssertEqual(shown.text,String(i))
            XCTAssertEqual(shown.byMe,i%2==0)
            pad.reply(to:shown)
        }
        XCTAssertEqual(pad.lines.count,12)
        XCTAssertEqual(pad.lines.map(\.text),Array(8..<20).reversed().map(String.init))
        pad.message="unfinished"
        pad.end()
        XCTAssertTrue(pad.byMe)
        XCTAssertEqual(pad.message,"")
        XCTAssertEqual(pad.lines,[])
    }
}

extension ProgressTests {
    @MainActor func testMigrationWithoutErasingHistory() throws {
        let dir=URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let url=dir.appendingPathComponent("old.json")
        let row=#"{"text":"喝水","language":"csl"}"#
        let old="{\"ui\":\"zh\",\"language\":\"csl\",\"tone\":62,\"speed\":-2,\"recent\":[\(row),\(row)]}"
        try Data(old.utf8).write(to:url)
        let s=Session(storage:.init(url:url))
        XCTAssertEqual(s.language,.csl)
        XCTAssertEqual(s.profile.recent.map(\.text),["喝水"])
        XCTAssertEqual(s.profile.tone,0)
        XCTAssertEqual(s.profile.speed,1)
        s.markFavorite()
        XCTAssertEqual(Session(storage:.init(url:url)).profile,s.profile)
    }

    @MainActor func testNeverOverwriteUnknownHistory() throws {
        let dir=URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let url=dir.appendingPathComponent("interrupted.json")
        for unusable in ["{\"saved\":[", "{\"version\":500}", "{\"language\":123}"] {
            let raw=Data(unusable.utf8)
            try raw.write(to:url)
            let s=Session(storage:.init(url:url))
            s.markFavorite()
            s.profile.ui = .zh
            XCTAssertEqual(try Data(contentsOf:url),raw)
            XCTAssertTrue(s.saveIssue)
        }
    }
}

extension ProgressTests {
    @MainActor func testClearPracticePreservesPreferences() throws {
        let dir=URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        let file=LocalFile(url:dir.appendingPathComponent("test.json"))
        let s=Session(storage:file)
        s.profile.ui = .en
        s.profile.tone=2
        s.profile.speed=0.5
        s.profile.rememberQueries=false
        s.profile.language = .csl
        let baseline=s.profile
        s.profile.recent=[word]
        s.rate(Study(.csl,"水"),good:true)
        s.markFavorite()
        s.complete(try XCTUnwrap(s.path().first))
        XCTAssertTrue(s.profile.hasPractice)
        s.clearPractice()
        XCTAssertFalse(s.profile.hasPractice)
        XCTAssertEqual(try file.read(),baseline)
    }
}

extension ProgressTests {
    func testReplyFromPracticePreservesEachDraft() {
        var pad=TalkPad()
        pad.message="Keep this draft"
        let line=TalkPad.Line(id:UUID(),byMe:true,text:"Hi!")
        pad.reply(to:line)
        XCTAssertFalse(pad.byMe)
        XCTAssertTrue(pad.message.isEmpty)
        pad.message="My reply"
        pad.switchSpeaker()
        XCTAssertEqual(pad.message,"Keep this draft")
        pad.reply(to:line)
        XCTAssertEqual(pad.message,"My reply")
        XCTAssertEqual(pad.lines,[line])
        pad.end()
        XCTAssertFalse(pad.hasDraft)
    }
}

extension ProgressTests {
    @MainActor func testRecallPlanAndPrivateHistory() throws {
        let app=Session(storage:.init(url:nil))
        app.profile.ui = .zh
        for language in SignLanguage.allCases {
            app.profile.language=language
            XCTAssertTrue(app.recallSelection.isEmpty)
            XCTAssertEqual(app.starterCards.count,3)
            XCTAssertTrue(app.starterCards.allSatisfy { $0.entry?.language==language })
        }
        app.profile.language = .asl
        let menu=try XCTUnwrap(app.library.byID["menu.hamburger"])
        let burger=try XCTUnwrap(app.library.byID["sign.hamburger"])
        let saved=Study(.asl,menu.zh,menu)
        let urgent=Study(.asl,"我想喝茶")
        app.profile.saved=[SavedLesson(lesson:saved)]
        app.profile.recent=[Study(.csl,"你好"),Study(.asl,burger.zh,burger),Study(.asl,"水"),Study(.asl,"咖啡"),Study(.asl,"明天"),Study(.asl,"昨天")]
        app.rate(urgent,good:false)
        XCTAssertEqual(app.recallSelection.map(\.text),["我想喝茶","汉堡","水","咖啡","明天"])
        app.profile.rememberQueries=false
        XCTAssertEqual(app.recallSelection,[urgent,saved])
        app.profile.language = .csl
        XCTAssertTrue(app.recallSelection.isEmpty)
        app.profile.rememberQueries=true
        XCTAssertEqual(app.recallSelection.map(\.text),["你好"])
        app.clearPractice()
        XCTAssertTrue(app.recallSelection.isEmpty)
    }
}
