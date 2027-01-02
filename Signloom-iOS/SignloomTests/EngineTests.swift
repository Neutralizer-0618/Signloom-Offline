import XCTest
import WebKit
@testable import Signloom

@MainActor
final class EngineTests: XCTestCase {
    func until(_ name:String, seconds:TimeInterval=6, _ check: @escaping () -> Bool) async throws {
        let end = Date().addingTimeInterval(seconds)
        while !check() && Date()<end { try await Task.sleep(for:.milliseconds(40)) }
        if !check() { XCTFail("Timeout waiting for \(name)"); throw Failure.timeout }
    }
    enum Failure: Error { case timeout }
    func session() async throws -> Session {
        let app=Session(storage:.init(url:nil))
        app.profile.autoplay=false
        app.profile.ui = .zh
        app.start()
        if let view = app.player.renderer {
            view.frame=CGRect(x:0,y:0,width:360,height:300)
        }
        try await until("load",seconds:18) { app.player.state == .ready && app.player.info.available }
        return app
    }

    func testInputRecovery() async throws {
        let app = try await session()
        let p=app.player
        app.submit("hello")
        try await until("hello") { p.info.tokens.first?.id=="hello" }
        app.submit("🪷")
        try await until("no result") { !p.info.available && !p.info.notes.isEmpty }
        XCTAssertTrue(p.info.word.isEmpty)
        XCTAssertNil(p.info.cue)
        XCTAssertFalse(p.time.playing)
        XCTAssertEqual(p.time.duration,0)
        XCTAssertEqual(app.profile.recent.map(\.text),["hello"])
        app.submit("我想喝水")
        try await until("new search") { p.info.query=="我想喝水" && p.info.available }
        XCTAssertEqual(p.info.tokens.map(\.id),["me","want","drink","water"])
        XCTAssertTrue(p.info.whole)
        app.submit(String(repeating:"A",count:1501))
        try await until("too long") { !p.info.available }
        XCTAssertTrue(p.info.notes.contains("1500"))
        app.submit("水")
        try await until("recovery") { p.info.tokens.map(\.id)==["water"] }
        XCTAssertEqual(p.info.word,"水")
        XCTAssertEqual(app.profile.recent.map(\.text),["水","我想喝水","hello"])
    }

    func testRapidChangesAndLiteralInput() async throws {
        let app=try await session()
        let p=app.player
        for i in 0..<14 { app.submit(i % 2 == 0 ? "你好" : "I want tea") }
        app.submit("你想喝水吗？")
        try await until("final request") { p.info.query=="你想喝水吗？" && p.info.tokens.count==4 }
        XCTAssertEqual(p.info.cue?.kind,"raise")
        XCTAssertEqual(p.info.camera,.view)
        let literal="我想🪷水"
        app.submit(literal)
        try await until("mixed response") { p.info.query==literal }
        XCTAssertTrue(p.info.partial)
        XCTAssertFalse(p.info.whole)
        XCTAssertFalse(p.info.canPlayAll)
        XCTAssertTrue(p.info.available)
        let quoted = #"a ' " ; <> / \ b"#
        app.submit(quoted)
        try await until("literal text") { p.info.query == quoted }
        XCTAssertEqual(p.state,.ready)
        app.submit("咖喱猪排饭")
        try await until("food") { p.info.query=="咖喱猪排饭" }
        XCTAssertTrue(p.info.tokens.contains { $0.spelled })
        XCTAssertTrue(p.info.whole)
    }
}

extension EngineTests {
    func testSwitchLanguageWhereIAm() async throws {
        let app=try await session()
        let p=app.player
        let water=try XCTUnwrap(app.library.byID["sign.water"])
        app.study(water,camera:.pair)
        try await until("dictionary by exact ID") { p.info.tokens.map(\.id) == ["water"] }
        app.tab = .discover
        app.setLanguage(.csl)
        XCTAssertEqual(app.tab,.discover)
        try await until("CSL water") { p.info.tokens.map(\.id) == ["cn:water"] }
        XCTAssertEqual(p.info.camera,.pair)
        XCTAssertEqual(app.active.entryID,"sign.cn:water")
        app.setInterface(.en)
        try await until("English text in CSL") { p.info.english && p.info.word == "Water" }
        XCTAssertEqual(app.search,"Water")
        XCTAssertEqual(p.info.lang,.csl)
        XCTAssertEqual(app.tab,.discover)
        app.submit("我想喝水")
        try await until("mixed languages") { p.info.query=="我想喝水" }
        XCTAssertTrue(p.info.english)
        XCTAssertEqual(p.info.tokens.map(\.id),["cn:me","cn:want","cn:drink","cn:water"])
        app.setInterface(.zh)
        try await until("Chinese text in CSL") { !p.info.english }
        XCTAssertEqual(app.search,"我想喝水")
        XCTAssertEqual(p.info.camera,.pair)
        XCTAssertFalse(p.time.playing)
    }
    func testBothLanguagesAndAllFaceTypes() async throws {
        let app=try await session()
        let p=app.player
        for language in [SignLanguage.asl,.csl] {
            app.setLanguage(language)
            for ui in [Interface.zh,.en] {
                app.setInterface(ui)
                let kinds = language == .asl ? ["statement","raise","wh","no"] : ["statement","cslYes","cslWh","cslNo"]
                for (index,kind) in kinds.enumerated() {
                    let item=try XCTUnwrap(app.library.byID["face.\(index)"])
                    app.study(item)
                    try await until("cue \(language) \(ui) \(kind)") {
                        p.info.serial == p.requested && p.info.english==ui.isEnglish && p.info.lang==language
                    }
                    XCTAssertEqual(p.info.cue?.kind,kind)
                    if index==1 {
                        XCTAssertEqual(p.info.cue?.first,language == .csl ? 0 : 3)
                        XCTAssertEqual(p.info.cue?.last,3)
                    }
                    if index>0 {
                        p.send("cue")
                        try await until("active range \(kind)") { p.info.cue?.active == true }
                        XCTAssertEqual(p.info.cue?.pose,language == .csl ? (index==1 ? "raise":"still") : kind)
                    }
                }
            }
        }
    }
}

extension EngineTests {
    func testTransportAndTransitions() async throws {
        let app=try await session()
        let p=app.player
        app.submit("我想喝水")
        try await until("fresh four-part sequence") { p.info.serial == p.requested && p.info.whole }
        XCTAssertEqual(p.info.positions.count,3)
        app.changeRate(0.25)
        p.seek(0.98)
        try await until("last word") { p.info.current == 3 && p.info.speed == 0.25 }
        app.setMode(false)
        p.pause()
        try await until("single") { !p.info.whole && !p.time.playing }
        XCTAssertEqual(p.info.tokens[p.info.current].id,"water")
        p.send("part",["index":1])
        try await until("step 2") { p.info.steps[1].selected }
        p.send("word",["index":1])
        p.pause()
        try await until("select want") { p.info.current==1 }
        app.setMode(true)
        p.send("join",["index":1])
        try await until("transition") { p.info.transition && p.time.playing }
        XCTAssertEqual(p.info.camera,.pair)
        XCTAssertEqual(p.info.speed,0.5)
        p.press("join")
        p.pause()
        try await until("restore previous rate") { p.info.speed==0.25 && !p.info.transition }
        p.press("loop")
        try await until("loop") { p.info.loop && p.time.playing }
        p.press("loop")
        p.press("practice")
        try await until("three rounds") { p.info.practice && !p.info.status.isEmpty }
        p.pause()
        try await until("pause practice") { !p.time.playing && !p.info.practice }
        XCTAssertTrue(p.info.status.isEmpty)
    }
}

extension EngineTests {
    func testSpellJustTheMissingTerm() async throws {
        let app=try await session()
        let p=app.player
        app.changeRate(0.25)
        app.submit("咖喱猪排饭")
        try await until("menu item") { p.info.serial == p.requested && !p.info.loops.isEmpty }
        XCTAssertEqual(p.info.loops.count,2)
        XCTAssertTrue(p.info.loops[0].label.contains("CURRY"))
        p.send("spell",["index":0])
        try await until("only CURRY") { p.info.transition && p.time.playing }
        XCTAssertEqual(p.info.excerpt.count,2)
        XCTAssertLessThan(p.info.excerpt.last ?? 1,0.55)
        XCTAssertEqual(p.info.speed,0.5)
        app.submit("你好")
        try await until("clear excerpt") { p.info.word=="你好" }
        XCTAssertTrue(p.info.excerpt.isEmpty)
        XCTAssertTrue(p.info.loops.isEmpty)
        XCTAssertFalse(p.info.transition)
        XCTAssertEqual(p.info.speed,0.25)
    }
}

extension EngineTests {
    func testGreetingExceptionAndAmbiguousPrompts() async throws {
        let app=try await session()
        let p=app.player
        for query in ["How are you?", "你好吗", "你好吗？", "How are you"] {
            app.submit(query)
            try await until("greeting") { p.info.query == query && p.info.serial==p.requested }
            XCTAssertEqual(p.info.cue?.kind,"greeting",query)
            XCTAssertFalse(p.info.cue?.hasTiming == true,query)
            p.seek(0.9)
            try await until("seek") { p.time.fraction > 0.89 }
            XCTAssertEqual(p.info.cue?.pose,"still",query)
        }
        for (query,key) in [("洗手间在哪里？","wh"),("我叫 Alex。","partial"),("我想喝水。你想喝水吗？","split")] {
            app.submit(query)
            try await until(query) { p.info.serial==p.requested }
            XCTAssertEqual(p.info.cue?.kind,key,query)
        }
    }
}

extension EngineTests {
    func testSameSignsDifferentCues() async throws {
        let app=try await session()
        let p=app.player
        for lang in [SignLanguage.asl,.csl] {
            app.setLanguage(lang)
            app.tab = .review
            app.newQuiz(.expression)
            try await until("face round") { p.info.serial==p.requested && p.info.camera == .face }
            app.answerQuiz(nil)
            let question=try XCTUnwrap(app.library.byID["face.1"])
            let statement=try XCTUnwrap(app.library.byID["face.0"])
            app.compareExpression(question)
            try await until("question") { p.info.serial==p.requested && p.info.cue?.pose=="raise" && p.info.current==3 && !p.time.playing }
            let ids=p.info.tokens.map(\.id)
            let timestamp=p.time.fraction
            app.compareExpression(statement)
            try await until("statement") { p.info.serial==p.requested && p.info.current==3 && p.info.cue?.pose=="still" && !p.time.playing }
            XCTAssertEqual(ids,p.info.tokens.map(\.id))
            XCTAssertEqual(timestamp,p.time.fraction,accuracy:0.001)
            XCTAssertEqual(app.due.count,1)
            app.closeQuiz()
            XCTAssertEqual(app.tab,.review)
        }
    }
}

extension EngineTests {
    func testQuizRemovesVisualClues() async throws {
        let app=try await session()
        app.newQuiz(.expression)
        let p=app.player
        try await until("quiz") { p.info.serial==p.requested && p.info.camera == .face }
        let web=try XCTUnwrap(p.renderer)
        let noClues=try await web.evaluateJavaScript("document.documentElement.classList.contains('blind') && getComputedStyle(document.getElementById('fcMarks')).display==='none'")
        XCTAssertTrue(noClues as? Bool == true)
        let answer=try XCTUnwrap(app.quiz?.target)
        app.answerQuiz(answer)
        try await until("answer") { p.info.serial==p.requested && p.info.current==3 }
        let guided=try await web.evaluateJavaScript("!document.documentElement.classList.contains('blind')")
        XCTAssertTrue(guided as? Bool == true)
        XCTAssertEqual(app.quiz?.correctCount,1)
        XCTAssertTrue(app.due.isEmpty)
    }
}

extension EngineTests {
    func testPrivatePracticeStaysOutOfHistory() async throws {
        let session=try await session()
        session.submit("coffee")
        try await until("regular history") { session.profile.recent.first?.text == "coffee" }
        let expected=session.profile
        session.run(Study(.asl,"Good morning!"),remember:false)
        try await until("temporary lesson") { session.player.info.query=="Good morning!" }
        XCTAssertEqual(session.profile,expected)
        session.profile.rememberQueries=false
        session.submit("water")
        try await until("no history") { session.player.info.query=="water" }
        XCTAssertEqual(session.profile.recent,expected.recent)
    }
}

extension EngineTests {
    func testColdStartLatestRequest() async throws {
        let app=Session(storage:.init(url:nil))
        app.profile.ui = .zh
        app.profile.autoplay=false
        app.profile.showFace=false
        app.start()
        app.player.renderer?.frame=CGRect(x:0,y:0,width:355,height:300)
        for _ in 0..<34 { app.submit("water") }
        app.submit("你想喝水吗？")
        let p=app.player
        try await until("cold boot",seconds:15) { p.state == .ready }
        try await until("latest study request") { p.info.query=="你想喝水吗？" && p.info.serial == p.requested }
        let hidden=try await p.renderer?.evaluateJavaScript("document.documentElement.classList.contains('no-portrait')")
        XCTAssertEqual(hidden as? Bool,true)
        XCTAssertEqual(app.profile.recent.map(\.text),["你想喝水吗？"])
    }
    func testRendererRecovery() async throws {
        let app=try await session()
        let p=app.player
        app.submit("我想喝水")
        try await until("phrase") { p.info.query=="我想喝水" && p.time.duration>5 }
        p.press("pair")
        p.seek(0.55)
        try await until("original time") { p.info.camera == .pair && abs(p.time.fraction-0.55)<0.002 }
        let old=try XCTUnwrap(p.renderer)
        p.webViewWebContentProcessDidTerminate(old)
        XCTAssertEqual(p.state,.failed)
        XCTAssertEqual(p.issue,.webContent)
        app.start()
        XCTAssertNil(p.issue)
        p.renderer?.frame=old.frame
        try await until("recreated",seconds:18) { p.state == .ready && p.info.query=="我想喝水" && p.info.serial==p.requested }
        try await Task.sleep(for:.milliseconds(200))
        XCTAssertEqual(p.info.camera,.pair)
        XCTAssertEqual(p.time.fraction,0.55,accuracy:0.003)
        XCTAssertFalse(p.time.playing)
        XCTAssertEqual(app.profile.recent.count,1)
        p.webViewWebContentProcessDidTerminate(old)
        XCTAssertEqual(p.state,.ready)
        XCTAssertFalse(p.renderer === old)
    }
    func testQuizRecovery() async throws {
        let app=try await session()
        let p=app.player
        app.submit("coffee")
        try await until("prompt") { p.info.tokens.first?.id=="coffee" }
        app.newQuiz(.expression)
        let target=try XCTUnwrap(app.quiz?.target)
        try await until("question") { p.info.query==target.zh && p.info.camera == .face }
        let old=try XCTUnwrap(p.renderer)
        p.webViewWebContentProcessDidTerminate(old)
        app.start()
        p.renderer?.frame=old.frame
        try await until("recreated",seconds:18) { p.state == .ready && p.info.serial==p.requested && p.info.available }
        try await Task.sleep(for:.milliseconds(200))
        XCTAssertEqual(p.info.query,target.zh)
        XCTAssertEqual(p.info.camera,.face)
        let blind=try await p.renderer?.evaluateJavaScript("document.documentElement.matches('.blind.cue-test')")
        XCTAssertEqual(blind as? Bool,true)
        XCTAssertEqual(app.quiz?.target.id,target.id)
        XCTAssertEqual(app.quiz?.answered,false)
        app.closeQuiz()
        try await until("return") { p.info.tokens.first?.id=="coffee" }
    }
}

extension EngineTests {
    func testKeepSelectedSignAcrossQuizAndRetry() async throws {
        let app=try await session()
        let p=app.player
        app.submit("我想喝水")
        try await until("phrase") { p.info.query=="我想喝水" && p.info.whole }
        app.setMode(false)
        p.send("word",["index":2])
        p.seek(0.73)
        p.pause()
        try await until("drink") { !p.info.whole && p.info.current==2 && !p.time.playing }
        app.newQuiz(.word)
        try await until("guess") { p.info.tokens.count==1 && p.info.camera == .face }
        app.closeQuiz()
        try await until("selected sign") { p.info.current==2 && !p.info.whole && abs(p.time.fraction-0.73)<0.002 }
        let old=try XCTUnwrap(p.renderer)
        p.webViewWebContentProcessDidTerminate(old)
        let before=p.requested
        app.start()
        p.renderer?.frame=old.frame
        try await until("retry",seconds:15) { p.info.serial > before && p.info.current==2 && !p.info.whole && abs(p.time.fraction-0.73)<0.002 }
        XCTAssertFalse(p.time.playing)
        XCTAssertEqual(p.info.tokens[p.info.current].id,"drink")
    }
}

extension EngineTests {
    func testCSLActiveHandFramingInWebKit() async throws {
        let s=try await session()
        let p=s.player
        let view=try XCTUnwrap(p.renderer)
        s.setLanguage(.csl)
        for sign in ["textMessage","chat","white","teach","cola","hospital","gohome"] {
            let item=try XCTUnwrap(s.library.byID["sign.cn:"+sign])
            s.study(item,camera:.face)
            try await until(sign) { p.info.tokens.first?.id=="cn:"+sign && p.info.camera == .face }
            p.send("part",["index":2])
            try await until("step three") { p.info.steps.last?.selected==true }
            let coverage=try await view.callAsyncJavaScript("""
                await Promise.race([new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done))),new Promise(done=>setTimeout(done,800))]);
                const c=document.getElementById("hands"),g=c.getContext("webgl2");
                const a=new Uint8Array(c.width*c.height*4);
                g.readPixels(0,0,c.width,c.height,g.RGBA,g.UNSIGNED_BYTE,a);
                let count=0;
                for(let i=3;i<a.length;i+=4) if (a[i]>120) count++;
                return [count, c.width, c.height, innerWidth, innerHeight];
                """,arguments:[:],in:nil,contentWorld:.page)
            let stats=try XCTUnwrap(coverage as? [Int],"\(String(describing:coverage))")
            XCTAssertGreaterThan(stats[1]*stats[2],1,"\(stats)")
            let fraction=Double(stats[0])/Double(max(1,stats[1]*stats[2]))
            XCTAssertGreaterThan(fraction,0.035,sign)
        }
    }
}

extension EngineTests {
    func testEveryContrastOnDeviceEngine() async throws {
        let app=try await session()
        let p=app.player
        for language in SignLanguage.allCases {
            app.setLanguage(language)
            for pair in app.library.contrasts(in:language) {
                app.newQuiz(.expression)
                XCTAssertEqual(app.quiz?.choices,pair)
                app.answerQuiz(pair[0])
                // Feedback always reveals the true target, which might be the question.
                XCTAssertEqual(app.quiz?.compared,app.quiz?.target.id)
                app.compareExpression(pair[0])
                try await until("neutral \(pair[0].id)") {
                    p.info.serial==p.requested && p.info.current==p.info.tokens.count-1 &&
                    p.info.cue?.pose=="still" && p.time.fraction>0.5 && !p.time.playing
                }
                let neutralTime=p.time.fraction, ids=p.info.tokens.map(\.id)
                XCTAssertGreaterThanOrEqual(ids.count,2)
                app.compareExpression(pair[1])
                try await until("question \(pair[1].id)") {
                    p.info.serial==p.requested && p.info.current==p.info.tokens.count-1 &&
                    p.info.cue?.pose=="raise" && p.time.fraction>0.5 && !p.time.playing
                }
                XCTAssertEqual(ids,p.info.tokens.map(\.id))
                XCTAssertEqual(neutralTime,p.time.fraction,accuracy:0.001)
                XCTAssertEqual(p.info.cue?.first,language == .asl ? ids.count-1 : 0)
            }
            app.closeQuiz()
        }
    }
}

extension EngineTests {
    func testReturnFromQuizKeepsFirstPlayAndExcerpt() async throws {
        let app=try await session()
        let p=app.player
        try await until("preview") { p.info.previewing }
        app.newQuiz(.word)
        try await until("first guess") { p.info.serial==p.requested && p.info.tokens.count==1 }
        app.closeQuiz()
        try await until("initial course again") { p.info.serial==p.requested && p.info.current==3 }
        XCTAssertTrue(p.info.previewing)
        p.press("play")
        try await until("starts at first sign") { p.time.playing && p.info.current==0 }
        app.submit("咖喱猪排饭")
        try await until("spelling") { p.info.serial==p.requested && !p.info.loops.isEmpty }
        p.send("spell",["index":0])
        try await until("excerpt") { p.info.transition && p.info.excerpt.count==2 }
        let segment=p.info.excerpt
        p.seek((segment[0]+segment[1])/2)
        try await until("paused") { p.info.transition && !p.time.playing }
        app.newQuiz(.word)
        try await until("guess again") { p.info.serial==p.requested && p.info.tokens.count==1 }
        app.closeQuiz()
        try await until("excerpt back") { p.info.serial==p.requested && p.info.transition && !p.time.playing }
        XCTAssertEqual(p.info.excerpt,segment)
        XCTAssertEqual(p.info.speed,0.5)
        XCTAssertEqual(p.time.fraction,(segment[0]+segment[1])/2,accuracy:0.001)
    }
}

extension EngineTests {
    func testActiveBoundarySurvivesInterruption() async throws {
        let app=try await session()
        let p=app.player
        app.submit("我想喝水")
        try await until("sentence") { p.info.serial==p.requested && p.info.whole }
        p.press("loop")
        try await until("repeat") { p.info.loopChoice }
        p.send("join",["index":2])
        try await until("pair excerpt") { p.info.transition && p.info.boundary==2 && p.info.excerpt.count==2 }
        p.pause()
        try await until("paused boundary") { !p.time.playing }
        let pos=p.time.fraction, limits=p.info.excerpt
        app.newQuiz(.word)
        try await until("fresh question") { p.info.serial==p.requested && p.info.camera == .face && !p.info.loop }
        app.closeQuiz()
        try await until("back to boundary") { p.info.serial==p.requested && p.info.transition && p.info.boundary==2 && !p.time.playing }
        XCTAssertEqual(p.info.camera,.pair)
        XCTAssertEqual(p.info.excerpt,limits)
        XCTAssertEqual(p.time.fraction,pos,accuracy:0.001)
        p.press("join")
        try await until("stay on repeat") { !p.info.transition && p.info.loop && p.info.speed == 1.0 }
        p.pause()
    }
}

extension EngineTests {
    func testMatchedIntentsDoNotChangeOriginalInput() async throws {
        let app=try await session()
        let p=app.player
        for lang in [SignLanguage.asl, .csl] {
            app.setLanguage(lang)
            let questions=[
                ("turn.80",lang == .asl ? "raise":"checkCSL"),
                ("turn.24","check"),
                ("turn.32",lang == .asl ? "wh":"cslWh"),
                ("turn.40",lang == .asl ? "raise":"checkCSL"),
                ("turn.128","split"),
                ("sample.2",lang == .asl ? "greeting":"checkCSL")
            ]
            for (key,expected) in questions {
                let entry=try XCTUnwrap(app.library.byID[key])
                var first:[String]=[]
                var cue:FaceHint?
                for query in [entry.zh,entry.en] {
                    app.submit(query)
                    try await until(query) { p.info.serial==p.requested && p.info.query==query }
                    XCTAssertEqual(p.info.cue?.kind,expected,query)
                    XCTAssertEqual(app.search,query)
                    if !first.isEmpty {
                        XCTAssertEqual(p.info.tokens.map(\.id),first)
                        XCTAssertEqual(cue?.first,p.info.cue?.first)
                        XCTAssertEqual(cue?.last,p.info.cue?.last)
                    }
                    first=p.info.tokens.map(\.id)
                    cue=p.info.cue
                }
            }
            // Do not match a fragment inside a different phrase or silently turn a statement into a question.
            for text in ["Want some milk tea.", "Want some milk tea? Maybe tomorrow.", "你想要水吗？"] {
                app.submit(text)
                try await until(text) { p.info.serial==p.requested && p.info.query==text }
                if text.contains("？") {
                    XCTAssertNotEqual(p.info.cue?.kind,"statement")
                } else {
                    XCTAssertFalse(p.info.cue?.hasTiming == true)
                }
            }
        }
    }
}

extension EngineTests {
    func testRecallNoImplicitGradeAndRestore() async throws {
        let app=try await session()
        let p=app.player
        try await until("opening cue") { p.info.current==3 && p.info.previewing }
        let initial=p.time.fraction
        app.tab = .review
        app.profile.recent=[Study(.asl,"water"),Study(.asl,"coffee")]
        let baseline=app.profile
        app.beginRecall(.read)
        try await until("masked prompt") { app.cardComplete && p.info.camera == .face }
        app.recordCard(true)
        XCTAssertEqual(app.recall?.results.count,0)
        app.finishRecall()
        try await until("closing restores cue") { p.info.serial==p.requested && p.info.current==3 }
        XCTAssertEqual(app.tab,.review)
        XCTAssertEqual(app.profile,baseline)
        app.beginRecall(.read)
        try await until("new prompt") { app.cardComplete && p.info.tokens.first?.id=="water" }
        app.revealCard()
        app.recordCard(false)
        app.recordCard(true)
        try await until("next prompt") { app.cardComplete && p.info.tokens.first?.id=="coffee" }
        XCTAssertEqual(app.recall?.results.count,1)
        XCTAssertEqual(app.due.map(\.lesson.text),["water"])
        app.revealCard()
        app.recordCard(true)
        XCTAssertEqual(app.recall?.known,1)
        XCTAssertEqual(app.recall?.retry.map(\.text),["water"])
        app.undoCard()
        try await until("restore second") { app.cardComplete && app.recall?.revealed==true }
        XCTAssertEqual(app.profile.saved.count,1)
        app.recordCard(true)
        app.repeatMissedCards()
        try await until("only missed") { app.cardComplete && p.info.tokens.first?.id=="water" }
        XCTAssertEqual(app.recall?.cards.count,1)
        app.revealCard()
        app.recordCard(true)
        XCTAssertTrue(app.due.isEmpty)
        XCTAssertTrue(app.profile.saved.allSatisfy { !$0.favorite && $0.level==1 })
        app.finishRecall()
        try await until("return to original example") { p.info.serial==p.requested && p.info.previewing && p.info.current==3 }
        XCTAssertEqual(p.time.fraction,initial,accuracy:0.01)
        XCTAssertEqual(app.profile.recent,baseline.recent)
        XCTAssertEqual(app.active.entryID,"face.1")
    }

    func testRecallMissingSignsAndRecovery() async throws {
        let app=try await session()
        let p=app.player
        app.profile.recent=[Study(.asl,"我想🪷水"),Study(.asl,"I want water")]
        app.beginRecall(.sign)
        try await until("partial card") { app.cardLoaded && p.info.partial }
        XCTAssertFalse(app.cardComplete)
        app.revealCard()
        app.recordCard(true)
        XCTAssertTrue(app.profile.saved.isEmpty)
        XCTAssertEqual(app.recall?.results.count,0)
        app.recordCard(nil)
        try await until("sign prompt") { app.cardComplete && p.info.camera == .view }
        XCTAssertEqual(app.recall?.skipped,1)
        XCTAssertFalse(p.time.playing)
        app.revealCard()
        try await until("check answer") { app.cardComplete && p.info.camera == .view }
        app.finishRecall()
        try await until("back to preview") { p.info.serial==p.requested && p.info.previewing }
        app.profile.recent=[Study(.asl,"water")]
        app.beginRecall(.read)
        try await until("before interruption") { app.cardComplete && p.info.camera == .face }
        let old=try XCTUnwrap(p.renderer)
        p.webViewWebContentProcessDidTerminate(old)
        XCTAssertFalse(app.cardLoaded)
        app.start()
        p.renderer?.frame=old.frame
        try await until("restored after retry",seconds:18) { app.cardComplete && p.info.camera == .face }
        let masked=try await p.renderer?.evaluateJavaScript("document.documentElement.matches('.blind')")
        XCTAssertEqual(masked as? Bool,true)
        XCTAssertTrue(app.profile.saved.isEmpty)
        app.finishRecall()
    }
}

extension EngineTests {
    func testInitialSetupNeverBecomesTheActiveLesson() async throws {
        let app=Session(storage:.init(url:nil))
        app.profile.ui = .zh
        app.start()
        let p=app.player
        p.renderer?.frame=CGRect(x:0,y:0,width:360,height:300)
        var observed=[FrameInfo]()
        p.didChange={ frame in if frame.available { observed.append(frame) } }
        try await until("first full lesson",seconds:18) { p.info.previewing && p.info.current==3 }
        let first=try XCTUnwrap(observed.first)
        XCTAssertGreaterThan(first.serial,0)
        XCTAssertTrue(first.previewing,"Unexpected first frame: \(first.query) \(first.word)")
        XCTAssertEqual(first.query,app.active.name(app.l))
        XCTAssertEqual(first.english,app.l.isEnglish)
        XCTAssertEqual(first.current,3)
        XCTAssertEqual(first.tokens.map(\.id),["you","want","drink","water"])
    }
}

extension EngineTests {
    func testImmediateRecallDuringColdStart() async throws {
        let app=Session(storage:.init(url:nil))
        app.profile.autoplay=false
        app.setInterface(.zh)
        app.start()
        let p=app.player
        p.renderer?.frame=CGRect(x:0,y:0,width:360,height:300)
        app.tab = .review
        app.beginRecall(.read)
        app.finishRecall()
        try await until("return before web view finishes loading",seconds:18) {
            p.info.serial==p.requested && p.info.current==3 && p.info.previewing
        }
        XCTAssertEqual(p.info.word,"水")
        XCTAssertEqual(p.info.query,app.active.text)
        XCTAssertFalse(p.time.playing)
        XCTAssertTrue(app.profile.recent.isEmpty)
        XCTAssertNil(app.recall)
    }
}

extension EngineTests {
    func testFlipSameCardsWithoutExtraReviewCredit() async throws {
        let app=try await session()
        let p=app.player
        let cards=[Study(.asl,"咖喱猪排饭"),Study(.asl,"我想🪷水"),Study(.asl,"汉堡")]
        for card in cards {
            app.rate(card,good:false,now:Date(timeIntervalSince1970:1700000000+Double(app.currentReviews.count)))
        }
        app.beginRecall(.sign)
        try await until("the first example") { app.cardComplete && !p.info.loops.isEmpty }
        XCTAssertTrue(p.info.tokens.contains(where:\.spelled))
        app.flipRecallDirection()
        XCTAssertEqual(app.recall?.direction,.sign)
        for card in cards {
            try await until(card.text) { app.cardLoaded && p.info.query==card.text }
            if p.info.partial { app.recordCard(nil); continue }
            app.revealCard()
            try await until("uncovered") { app.cardComplete }
            app.recordCard(true)
        }
        XCTAssertEqual(app.recall?.skipped,1)
        XCTAssertEqual(app.recall?.known,2)
        XCTAssertEqual(app.due.map(\.lesson),[cards[1]])
        app.flipRecallDirection()
        XCTAssertEqual(app.recall?.cards,[cards[0],cards[2]])
        XCTAssertEqual(app.recall?.direction,.read)
        for card in [cards[0],cards[2]] {
            try await until("other direction") { app.cardComplete && p.info.query==card.text && p.info.camera == .face }
            XCTAssertEqual(app.recall?.masked,true)
            app.revealCard()
            app.recordCard(true)
        }
        XCTAssertEqual(app.profile.saved.map(\.level),[1,0,1])
        app.finishRecall()
    }
}

extension EngineTests {
    func testSmartSearchAndPolarity() async throws {
        let s=try await session(), p=s.player
        for lang in SignLanguage.allCases {
            s.setLanguage(lang)
            let prefix=lang == .asl ? "" : "cn:"
            for (text,plan) in [
                ("我希望雨不停的下","me hope rain continue"),
                ("我希望雨不停地下","me hope rain continue"),
                ("I hope it keeps raining.","me hope rain continue"),
                ("我希望雨停下来","me hope rain stop"),
                ("我希望明天不下雨","me hope tomorrow not rain"),
                ("我不希望明天下雨","me not hope tomorrow rain"),
                ("我希望你来","me hope you come"),
                ("我想唠唠嗑","me want chat")
            ] {
                s.submit(text)
                try await until(text) { p.info.query==text && p.info.serial==p.requested }
                XCTAssertEqual(p.info.tokens.map(\.id), plan.split(separator:" ").map{ prefix+String($0) },text)
                XCTAssertEqual(p.info.lang,lang)
                XCTAssertTrue(p.info.available && p.info.canPlayAll)
                XCTAssertFalse(p.info.literal)
                XCTAssertEqual(s.active.text,text)
            }
            s.submit("我希望雨不停的下")
            try await until("matched") { p.info.query=="我希望雨不停的下" && !p.info.changes.isEmpty }
            p.send("press",["id":"pair"])
            try await until("both") { p.info.camera == .pair }
            p.send("literal")
            try await until("compare") { p.info.literal }
            XCTAssertEqual(p.info.query,"我希望雨不停的下")
            p.send("literal")
            try await until("restore") { !p.info.literal && p.info.tokens.last?.id==prefix+"continue" }
            XCTAssertEqual(p.info.camera,.pair)
            XCTAssertTrue(p.info.whole)
            s.submit("My name is Hope.")
            try await until("name") { p.info.query=="My name is Hope." }
            XCTAssertFalse(p.info.tokens.contains { $0.id==prefix+"hope" })
            s.study(try XCTUnwrap(s.library.byID["vocab.accident"]))
            try await until("spelled") { !p.info.spellingNote.isEmpty }
            XCTAssertTrue(p.info.tokens.allSatisfy { $0.id.hasPrefix(prefix+"@") })
            s.submit("我想喝水")
            try await until("clean") { p.info.query=="我想喝水" && p.info.changes.isEmpty && p.info.spellingNote.isEmpty }
            XCTAssertEqual(p.info.tokens.last?.id,prefix+"water")
        }
    }
}

extension EngineTests {
    func testSentenceStructureAndRoles() async throws {
        let session=try await session(), p=session.player
        for language in SignLanguage.allCases {
            session.setLanguage(language)
            for (example,kind,plan) in [
                ("我希望雨不停的下","wish","me hope rain continue"),
                ("我想你明天来","wish","me hope tomorrow you come"),
                ("我希望雨继续下","wish","me hope rain continue"),
                ("我希望明天不下雨","negative","me hope tomorrow not rain"),
                ("我不希望明天下雨","negative","me not hope tomorrow rain"),
                ("你明天想喝什么？","wh","tomorrow you want drink what"),
                ("What would you like to drink tomorrow?","wh","tomorrow you want drink what"),
                ("Do you want to drink coffee tomorrow?","polar","tomorrow you want drink coffee"),
                ("明天我想买白鞋","time","tomorrow me want buy white shoes"),
                ("I want to buy white shoes tomorrow.","time","tomorrow me want buy white shoes")
            ] {
                session.submit(example)
                try await until(example) { p.info.serial == p.requested && p.info.query==example }
                XCTAssertEqual(p.info.grammar?.kind,kind,example)
                XCTAssertEqual(p.info.grammar?.roles.count,p.info.tokens.count)
                let result=p.info.tokens.map{$0.id.replacingOccurrences(of:"cn:",with:"")}.joined(separator:" ")
                XCTAssertEqual(result,plan,example)
                XCTAssertTrue(p.info.canPlayAll)
            }
            session.submit("I don't know whether it will rain.")
            try await until("unresolved condition") { p.info.serial == p.requested }
            XCTAssertNil(p.info.grammar)
        }
    }
}

extension EngineTests {
    func testMultilingualLessonAndAvatar() async throws {
        let app = try await session(), p=app.player
        app.setAvatar(.woman)
        app.setInterface(.es)
        try await until("Spanish") { p.info.avatar == .woman && p.info.english && p.info.word=="Agua" }
        XCTAssertEqual(p.info.cue?.title,"Levanta las cejas")
        let previous=p.requested
        app.setInterface(.en)
        XCTAssertEqual(p.info.word,"Water")
        app.setInterface(.es)
        XCTAssertEqual(p.info.word,"Agua")
        XCTAssertEqual(p.requested,previous)
        for language in SignLanguage.allCases {
            app.setLanguage(language)
            for (q,ending) in [("Espero que siga lloviendo","rain continue"),("Ojalá no deje de llover.","rain continue"),
                               ("Espero que deje de llover.","rain stop"),("Quiero aprender lengua de señas.","learn sign"),
                               ("¿Quieres tomar agua?","water"),("agua","water")] {
                app.submit(q)
                try await until("Spanish phrase") { p.info.serial == p.requested }
                XCTAssertTrue(p.info.available && !p.info.partial,q)
                XCTAssertEqual(p.info.query,q)
                XCTAssertEqual(p.info.avatar,.woman)
                let actual=p.info.tokens.map{$0.id.replacingOccurrences(of:"cn:",with:"")}.joined(separator:" ")
                XCTAssertTrue(actual.hasSuffix(ending),"\(q) in \(language): \(actual)")
                if q=="agua" { XCTAssertEqual(p.info.word,"Agua") }
            }
        }
        app.setInterface(.hant)
        app.submit("我希望雨不停地下")
        try await until("繁體") { p.info.serial == p.requested && !p.info.english }
        XCTAssertEqual(p.info.tokens.last?.id,"cn:continue")
        XCTAssertEqual(p.info.tokens.last?.label,"繼續")
        app.submit("我想學手語")
        try await until("學手語") { p.info.serial == p.requested }
        XCTAssertTrue(p.info.available && !p.info.partial)
        XCTAssertEqual(p.info.query,"我想學手語")
        app.setAvatar(.man)
        try await until("Man") { p.info.avatar == .man }
        XCTAssertEqual(app.search,"我想學手語")
    }
    func testFourLanguages() throws {
        XCTAssertEqual(Interface.allCases.count,4)
        let old=try JSONDecoder().decode(Profile.self,from:Data(#"{"ui":"zh","language":"csl","recent":[{"language":"csl","text":"我想喝水"}]}"#.utf8))
        XCTAssertEqual(old.avatar,.man)
        var fresh=old
        fresh.avatar = .woman
        fresh.ui = .es
        let restored=try JSONDecoder().decode(Profile.self,from:JSONEncoder().encode(fresh))
        XCTAssertEqual(restored.avatar,.woman)
        XCTAssertEqual(restored.ui,.es)
        XCTAssertEqual(restored.recent,old.recent)
        let library=Library.shared
        XCTAssertEqual(Set(Interface.spanish.titles.keys),Set(library.entries.map(\.id)))
        XCTAssertTrue(Interface.spanish.titles.values.allSatisfy{!$0.isEmpty})
        XCTAssertEqual(Interface.spanish.steps.count,3511)
        XCTAssertTrue(Interface.spanish.steps.values.allSatisfy{!$0.isEmpty})
        XCTAssertEqual(Interface.es("","Tone 4"),"Tono 4")
        XCTAssertEqual(Interface.hant("学习手语",""),"學習手語")
        for lang in SignLanguage.allCases {
            XCTAssertTrue(library.search("agua",language:lang).contains{$0.zh=="水"})
            XCTAssertTrue(library.search("學習",language:lang).contains{$0.zh.contains("学")})
        }
    }
}

extension EngineTests {
    func testFourTrackQueries() async throws {
        let app=try await session(), p=app.player
        let lines=[
            ["我希望雨不停的下","我希望雨繼續下","I hope it keeps raining.","Espero que siga lloviendo"],
            ["我希望雨停下来","我希望雨停下來","I hope it stops raining.","Ojalá deje de llover."],
            ["我希望明天不下雨","我希望明天不下雨","I hope it doesn't rain tomorrow.","Espero que mañana no llueva."],
            ["我想学手语","我想學手語","I want to learn sign language.","Quiero aprender lengua de señas."],
            ["我想喝水","我想飲水","I want to drink water.","Quiero beber agua."],
            ["我不想喝水","我唔想飲水","I don't want to drink water.","No quiero beber agua."],
            ["你想喝水吗？","你想喝水嗎？","Do you want to drink water?","¿Quieres tomar agua?"],
            ["地铁","捷運","subway","Metro"],
            ["水","水","Water","Agua"],
            ["谢谢","多謝晒","Thank you.","Gracias."],
            ["我希望一直下雪","我希望一直下雪","I hope it keeps snowing.","Espero que siga nevando."],
            ["我想喝咖啡","我想飲咖啡","I want to drink coffee.","Quiero tomar café."]]
        for lang in SignLanguage.allCases {
            app.setLanguage(lang)
            for line in lines {
                var reference=[String]()
                for (ui,phrase) in zip([Interface.zh,.hant,.en,.es],line) {
                    app.setInterface(ui)
                    app.submit(phrase)
                    try await until("new input") { p.info.serial==p.requested }
                    XCTAssertEqual(p.info.query,phrase)
                    XCTAssertTrue(p.info.available && !p.info.partial,"\(lang) \(phrase)")
                    let ids=p.info.tokens.map(\.id)
                    if reference.isEmpty { reference=ids }
                    XCTAssertEqual(ids,reference,"\(lang) \(phrase)")
                }
            }
        }
    }
}

extension EngineTests {
    func testDirectionsAndUnseenWords() async throws {
        let app=try await session(), p=app.player
        XCTAssertEqual(MeaningChoice("我希望你可以不停地下来")?.alternative,"我希望雨可以不停地下")
        XCTAssertNil(MeaningChoice("你可以写下来吗？"))
        for lang in SignLanguage.allCases {
            app.setLanguage(lang)
            let pre=lang == .asl ? "" : "cn:"
            for (q,ids) in [
                ("我希望你可以不停地下来","me hope you can descend come continue"),
                ("我希望你可以不停地下来表示这个意思","me hope you can descend come continue"),
                ("我希望你可以不停的下去","me hope you can descend go continue"),
                ("我希望雨可以不停地下","me hope can rain continue"),
                ("我希望雨可以不停的下","me hope can rain continue"),
                ("先别走，等我一下。","first not walk wait me"),
                ("我希望雨停下来","me hope rain stop")
            ] {
                app.submit(q)
                try await until(q) { p.info.serial==p.requested && p.info.query==q }
                XCTAssertEqual(p.info.tokens.map(\.id),ids.split(separator:" ").map{ pre+String($0) },q)
                XCTAssertFalse(p.info.partial)
                XCTAssertTrue(p.info.canPlayAll && p.info.whole && p.info.rescue.isEmpty)
            }
            for q in ["我想喝茉莉奶绿","小林想吃麻辣烫","龘齉𠮷","我希望你可以不停地下来，给我带一盒杨梅","Meet Ana at 9:41."] {
                app.submit(q)
                try await until(q) { p.info.serial==p.requested && p.info.query==q }
                XCTAssertTrue(p.info.available && p.info.whole && !p.info.partial,q)
                XCTAssertTrue(p.info.tokens.allSatisfy{$0.id.hasPrefix("cn:") == (lang == .csl)},q)
                XCTAssertFalse(p.info.notes.contains("暂无动作"))
                if q.contains("希望") { XCTAssertTrue(p.info.tokens.prefix(7).map(\.id).contains(pre+"continue")) }
                if q.contains("小林") {
                    XCTAssertEqual(p.info.rescue.first?.value,"XIAO LIN")
                    XCTAssertFalse(p.info.loops.isEmpty)
                }
            }
            app.submit("我想喝水")
            try await until("clean") { p.info.serial==p.requested && p.info.tokens.last?.id==pre+"water" }
            XCTAssertTrue(p.info.rescue.isEmpty && p.info.loops.isEmpty)
        }
    }
}

extension EngineTests {
    func testClockAndCorrectionAndCatalog() async throws {
        let app=try await session(), p=app.player
        for lang in SignLanguage.allCases {
            app.setLanguage(lang)
            let pre=lang == .asl ? "" : "cn:"
            for (query, expected) in [("明天一点半见","tomorrow time digit1 digit3 digit0"),
                                      ("明天15:30见","tomorrow time digit1 digit5 digit3 digit0"),
                                      ("希望可以不停地下","hope can descend continue"),
                                      ("我希望雨可以不停地下来","me hope can rain continue")] {
                app.submit(query)
                try await until(query) { p.info.query==query && p.info.serial==p.requested }
                XCTAssertTrue(p.info.tokens.map(\.id).starts(with:expected.split(separator:" ").map{pre+String($0)}))
            }
            let item=try XCTUnwrap(app.library.byID["practice.daily-down-come"])
            app.study(item)
            try await until("from library") {p.info.serial==p.requested}
            let ids=p.info.tokens.map(\.id)
            XCTAssertTrue(ids.contains(pre+"descend") && ids.last==pre+"continue")
            app.submit("我希望你可以不停地下来")
            try await until("from input") {p.info.serial==p.requested}
            XCTAssertEqual(p.info.tokens.map(\.id),ids)
            p.send("literal")
            try await until("original lookup"){ p.info.literal }
            p.send("literal")
            try await until("restore direction"){ !p.info.literal && p.info.tokens.map(\.id)==ids }
        }
    }
}

extension EngineTests {
    func testOutingChoiceAndHistory() async throws {
        let app=try await session(), p=app.player
        let query="什么时候可以出去转一转"
        app.run(Study(.asl,query),camera:.pair)
        try await until("social") { p.info.serial==p.requested && p.info.query==query }
        let first=p.info.serial
        XCTAssertEqual(p.info.grammar?.outing,"social")
        XCTAssertEqual(p.info.grammar?.choices,["social","walk"])
        XCTAssertEqual(p.info.cue?.kind,"wh")
        XCTAssertTrue(p.info.whole && p.info.loops.isEmpty && p.info.rescue.isEmpty)
        XCTAssertEqual(p.info.tokens.map(\.id),["we","can","together","go","when"])
        let base=app.active
        app.markFavorite()
        app.selectOuting("walk",serial:first)
        try await until("walk") { p.info.serial==p.requested && p.info.grammar?.outing=="walk" }
        XCTAssertEqual(p.info.camera,.pair)
        XCTAssertEqual(p.info.query,query)
        XCTAssertTrue(p.info.tokens.map(\.id).contains("walk"))
        app.markFavorite()
        let roundTrip=try JSONDecoder().decode(Study.self,from:JSONEncoder().encode(app.active))
        XCTAssertNotEqual(base.id,roundTrip.id)
        XCTAssertEqual(roundTrip.outingSense,"walk")
        XCTAssertEqual(Set(app.profile.saved.map(\.id)),[roundTrip.id,base.id])
        app.setLanguage(.csl)
        try await until("change sign language") { p.info.serial==p.requested && p.info.lang == .csl }
        XCTAssertEqual(p.info.grammar?.outing,"walk")
        XCTAssertTrue(p.info.tokens.map(\.id).contains("cn:walk"))
        app.selectOuting("social",serial:p.info.serial)
        try await until("back") { p.info.serial==p.requested && p.info.grammar?.outing=="social" }
        XCTAssertNil(app.active.outingSense)
        XCTAssertEqual(p.info.tokens.map(\.id),["cn:we","cn:can","cn:together","cn:go","cn:what","cn:time"])
        app.submit("我想喝水")
        try await until("next") { p.info.serial==p.requested && p.info.tokens.last?.id=="cn:water" }
        let serial=p.requested
        app.selectOuting("walk",serial:first)
        XCTAssertEqual(p.requested,serial)
        XCTAssertNil(p.info.grammar?.outing)
        app.run(roundTrip)
        try await until("saved") { p.info.serial==p.requested && p.info.lang == .asl }
        XCTAssertEqual(p.info.grammar?.outing,"walk")
    }

    func testSocialInputsAndCatalog() async throws {
        let app=try await session(), p=app.player
        for lang in SignLanguage.allCases {
            app.setLanguage(lang)
            for q in ["什么时候可以出去转一转","什麼時候可以出去轉一轉","When can we hang out?","¿Cuándo podemos salir juntos?","咱们啥时候能出去 hang out 一下？","我什么时候可以跟朋友一起出去玩"] {
                app.submit(q)
                try await until(q) { p.info.serial==p.requested && p.info.query==q }
                XCTAssertEqual(p.info.grammar?.kind,"wh",q)
                XCTAssertTrue(p.info.available && p.info.whole && p.info.canPlayAll && p.info.loops.isEmpty,q)
                XCTAssertTrue(p.info.tokens.allSatisfy{!$0.id.contains("@") && !$0.id.isEmpty && $0.id.hasPrefix("cn:") == (lang == .csl)},q)
            }
            let entry=try XCTUnwrap(app.library.search("什么时候可以出去转一转",language:lang,limit:1).first)
            XCTAssertEqual(entry.id,"practice.outing-when")
            app.study(entry)
            try await until("entry") { p.info.serial==p.requested }
            XCTAssertEqual(p.info.grammar?.outing,"social")
            app.selectOuting("walk",serial:p.info.serial)
            try await until("entry alternative") { p.info.serial==p.requested }
            XCTAssertEqual(p.info.grammar?.outing,"walk")
            XCTAssertTrue(p.info.tokens.map(\.id).contains(lang == .asl ? "walk":"cn:walk"))
        }
    }
}

extension EngineTests {
    func testInvitationAndEmbeddedTopic() async throws {
        let app=try await session(), p=app.player
        let original="let's grab a coffee in the afternoon to talk about what happened recently."
        for lang in SignLanguage.allCases {
            app.setLanguage(lang)
            let expected = lang == .asl ? ["afternoon","we","together","drink","coffee","chat","recent","happen"] :
                ["cn:afternoon","cn:we","cn:together","cn:drink","cn:coffee","cn:chat","cn:recent"]
            app.submit(original)
            try await until("typed invitation") { p.info.serial==p.requested && p.info.query==original }
            XCTAssertEqual(p.info.tokens.map(\.id),expected)
            XCTAssertTrue(p.info.available && p.info.whole && p.info.canPlayAll && p.info.loops.isEmpty)
            XCTAssertFalse(["wh","cslWh"].contains(p.info.cue?.kind ?? ""))
            let pieces=try XCTUnwrap(p.info.grammar?.phrases)
            XCTAssertEqual(pieces.map(\.start),[0,1,5])
            XCTAssertEqual(pieces.map(\.end),[1,5,expected.count])
            XCTAssertEqual(pieces[1].zh,"一起喝咖啡")
            for part in pieces.reversed() {
                p.send("word",["index":part.start])
                try await until(part.source){ p.info.current == part.start }
            }
            p.send("literal")
            try await until("literal"){ p.info.literal && p.info.grammar?.phrases == nil }
            p.send("literal")
            try await until("match"){ !p.info.literal && p.info.tokens.map(\.id)==expected }
            let entry=try XCTUnwrap(app.library.search(original,language:lang,limit:1).first)
            XCTAssertEqual(entry.id,"practice.coffee-recent")
            app.study(entry)
            try await until("lesson") { p.info.serial==p.requested }
            XCTAssertEqual(p.info.tokens.map(\.id),expected)
            XCTAssertEqual(p.info.grammar?.phrases?.count,3)
            for q in ["Grab my coffee mug.","I don't want to grab coffee.", "Do you want to catch up on work?"] {
                app.submit(q)
                try await until(q) { p.info.serial==p.requested && p.info.query==q }
                XCTAssertNil(p.info.grammar?.phrases)
                if q.contains("don't") { XCTAssertTrue(p.info.tokens.contains { $0.id==(lang == .asl ? "not":"cn:not") }) }
            }
        }
    }
}
