import XCTest
import UIKit

@MainActor
final class FlowTests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }
    func launch(_ args: [String] = ["-StudyChinese"]) {
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-FreshProfile","-AppleLanguages","(zh-Hans)","-AppleLocale","zh_CN"] + args
        app.launch()
        // Closing the previous app as part of the next launch can leave the
        // outgoing WebContent process in XCTest's accessibility window lookup.
        // End each isolated test while its own automation session is still live.
        let testedApp = app!
        addTeardownBlock { @MainActor in
            if testedApp.state != .notRunning {
                testedApp.terminate()
                XCTAssertTrue(testedApp.wait(for:.notRunning,timeout:8))
            }
        }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 14))
        XCTAssertTrue(button("play").waitForExistence(timeout:16))
    }
    func button(_ id:String) -> XCUIElement { app.buttons[id].firstMatch }
    func label(_ id:String) -> XCUIElement { app.staticTexts[id].firstMatch }
    func tap(_ button:XCUIElement, timeout: TimeInterval = 5) {
        XCTAssertTrue(button.exists || button.waitForExistence(timeout:timeout),"Missing action \(button)")
        button.tap()
    }
    func tab(_ text: String) { tap(app.tabBars.buttons[text].firstMatch) }
    func waitLabel(_ id:String, _ value:String,timeout:TimeInterval=5) {
        let element = label(id)
        XCTAssertTrue(element.exists || element.waitForExistence(timeout:timeout))
        if element.label == value { return }
        let condition = NSPredicate(format:"label == %@",value)
        let predicate = XCTNSPredicateExpectation(predicate:condition,object:element)
        XCTAssertEqual(XCTWaiter.wait(for:[predicate],timeout:timeout),.completed,"\(id) expected \(value), got \(element.label)")
    }
    func shot(_ name:String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name=name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    func query(_ text:String) {
        let field=app.textFields["phrase"].firstMatch
        tap(field)
        if button("clearQuery").waitForExistence(timeout:1) { button("clearQuery").tap() }
        field.typeText(text)
        tap(button("submit"))
    }
    func testFirstLesson() {
        launch()
        waitLabel("word","水")
        shot("home")
        tap(button("camera.face"))
        XCTAssertTrue(button("camera.face").isSelected)
        tap(button("camera.pair"))
        XCTAssertTrue(button("camera.pair").isSelected)
        shot("pair")
        tap(button("camera.view"))
        tap(button("token.1"))
        tap(button("play"))
        shot("word")
    }
    func testFaceTiming() {
        launch()
        let hint = button("liveCue")
        XCTAssertTrue(hint.waitForExistence(timeout:5))
        XCTAssertTrue(hint.isHittable)
        XCTAssertTrue(hint.label.contains("现在"))
        shot("cueHome")
        tap(button("restart"))
        tap(button("play"))
        XCTAssertTrue(hint.label.contains("稍后"))
        shot("cueLater")
        tap(hint)
        waitLabel("word","水")
        XCTAssertTrue(hint.label.contains("现在"))
        XCTAssertEqual(button("play").label,"播放")
        shot("cueHere")
    }
    func testEnglishPreview() {
        launch(["-StudyEnglish"])
        waitLabel("word","Water")
        XCTAssertTrue(button("liveCue").label.contains("Sign 4"))
        shot("english")
        tap(button("play"))
        waitLabel("word","You")
        tap(button("play"))
        XCTAssertTrue(button("liveCue").label.contains("Coming up"))
    }
    func testContinuousSearch() {
        launch()
        query("hello")
        waitLabel("word","你好")
        shot("hello")
        query("water")
        waitLabel("word","水")
        query("Where is the bathroom?")
        XCTAssertTrue(button("token.1").waitForExistence(timeout:4))
        shot("bathroom")
    }
    func testMainTabs() {
        launch()
        tab("探索")
        shot("discover")
        tab("复习")
        shot("review")
        tab("交流")
        shot("talk")
        tab("练习")
        waitLabel("word","水")
    }
}

extension FlowTests {
    func testDictionaryInCSL() {
        launch()
        tab("探索")
        tap(button("language"))
        tap(button("CSL · 中国手语"))
        XCTAssertTrue(app.textFields["exploreSearch"].exists)
        let field=app.textFields["exploreSearch"]
        tap(field)
        field.typeText("water")
        shot("libraryCSL")
        tap(button("entry.sign.cn:water"))
        waitLabel("word","水")
        XCTAssertEqual(button("language").value as? String,"CSL")
        shot("cslWater")
    }
}

extension FlowTests {
    func testFoodLoop() {
        launch()
        query("pork katsu curry rice")
        let menu = button("spellMenu")
        tap(menu)
        shot("spellOptions")
        let curry=app.buttons.matching(NSPredicate(format:"label CONTAINS 'CURRY'")).firstMatch
        tap(curry)
        shot("spellPicked")
        XCTAssertTrue(button("exitExcerpt").waitForExistence(timeout:3))
        XCTAssertEqual(button("rate").value as? String,"0.5×")
        shot("spellLoop")
        tap(button("exitExcerpt"))
        XCTAssertEqual(button("rate").value as? String,"1×")
        query("hello")
        tap(button("jump.1"))
        shot("oneSign")
        XCTAssertTrue(button("jump.1").isSelected)
        XCTAssertEqual(button("play").label,"播放")
    }
}

extension FlowTests {
    func testRecognition() {
        launch()
        tab("复习")
        tap(button("quiz.expression"))
        XCTAssertTrue(button("answer.face.0").waitForExistence(timeout:6))
        XCTAssertFalse(label("word").exists)
        XCTAssertFalse(button("liveCue").exists)
        shot("quizPrompt")
        tap(button("answer.face.0"))
        XCTAssertTrue(label("quizResult").waitForExistence(timeout:4))
        tap(button("compare.face.0"))
        waitLabel("word","水")
        shot("flat")
        tap(button("compare.face.1"))
        waitLabel("word","水")
        shot("raised")
        tap(button("quizClose"))
        tap(button("quiz.word"))
        XCTAssertFalse(label("word").exists)
        tap(button("answerReveal"))
        shot("wordReveal")
        tap(button("nextRound"))
        XCTAssertFalse(label("word").exists)
        tap(button("quizClose"))
        tap(button("quiz.phrase"))
        tap(button("answerReveal"))
        tap(button("learnAnswer"))
        XCTAssertTrue(label("word").waitForExistence(timeout:5))
        XCTAssertTrue(app.textFields["phrase"].exists)
    }
}

extension FlowTests {
    func testRotationAndFocus() {
        launch()
        defer { XCUIDevice.shared.orientation = .portrait }
        XCTAssertTrue(button("play").isHittable)
        shot("compact")
        tap(button("expand"))
        shot("full")
        tap(button("portrait"))
        shot("faceOnly")
        tap(button("portrait"))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(button("camera.pair").waitForExistence(timeout:5))
        shot("landscape")
        XCTAssertTrue(button("play").isHittable,"Play button must be visible in landscape")
        tap(button("camera.pair"))
        shot("widePair")
        tap(button("expand"))
        shot("wideRegular")
        XCTAssertTrue(button("play").isHittable,"Play must remain visible without scrolling")
    }

    func testLargeType() {
        launch(["-StudyEnglish"])
        XCTAssertTrue(button("play").isHittable)
        XCTAssertTrue(button("camera.pair").isHittable)
        XCTAssertTrue(button("repeat3").isHittable)
        shot("largeType")
        tap(button("settings"))
        XCTAssertTrue(button("settingsDone").waitForExistence(timeout:4))
        shot("largeSettings")
        tap(button("settingsDone"))
        tab("Explore")
        XCTAssertTrue(app.textFields["exploreSearch"].waitForExistence(timeout:4))
        shot("largeExplore")
    }
}

extension FlowTests {
    func scrollFor(_ item:XCUIElement, up:Bool = true, steps:Int = 5) {
        for _ in 0..<steps {
            var direction=up
            if item.exists {
                let rect=item.frame
                if rect.midY < app.frame.height-105 && rect.midY > 70 && item.isHittable { return }
                direction=rect.midY > app.frame.height/2
            }
            let start=app.coordinate(withNormalizedOffset:CGVector(dx:0.08,dy:direction ? 0.75 : 0.4))
            let end=app.coordinate(withNormalizedOffset:CGVector(dx:0.08,dy:direction ? 0.42 : 0.73))
            start.press(forDuration:0.09,thenDragTo:end,withVelocity:.slow,thenHoldForDuration:0.18)
        }
        XCTAssertTrue(item.isHittable,"Couldn't scroll to \(item)")
    }
    func testReviewChoices() {
        launch()
        scrollFor(button("save"))
        tap(button("save"))
        scrollFor(button("gradeGood"))
        tap(button("gradeGood"))
        XCTAssertTrue(label("reviewDate").waitForExistence(timeout:3))
        shot("graded")
        scrollFor(button("undoGrade"))
        tap(button("undoGrade"))
        scrollFor(button("gradeAgain"))
        tap(button("gradeAgain"))
        scrollFor(button("seeReviews"))
        tap(button("seeReviews"))
        let remove=button("remove.asl:face.1")
        scrollFor(remove)
        tap(remove)
        XCTAssertTrue(button("removeConfirmed").waitForExistence(timeout:4))
        XCTAssertTrue(button("removeConfirmed").isHittable)
        shot("unsave")
        tap(button("removeConfirmed"))
        let gone = XCTNSPredicateExpectation(predicate:NSPredicate(format:"exists == false"),object:remove)
        let result=XCTWaiter.wait(for:[gone],timeout:4)
        shot("afterUnsave")
        XCTAssertEqual(result,.completed)
        let schedule=app.segmentedControls.buttons["复习计划"].firstMatch
        scrollFor(schedule)
        tap(schedule)
        XCTAssertTrue(remove.waitForExistence(timeout:4))
        shot("scheduled")
        tap(button("reviewRow.asl:face.1"))
        waitLabel("word","你")
    }
}

extension FlowTests {
    func testTwoRoles() {
        launch()
        tab("探索")
        let start=button("startDialogue")
        XCTAssertEqual(start.value as? String,"0 / 100")
        shot("routes")
        tap(start)
        waitLabel("roleText","你想用手语交流吗？")
        XCTAssertTrue(button("camera.face").isSelected)
        shot("theirTurn")
        scrollFor(button("myTurn"))
        tap(button("myTurn"))
        waitLabel("roleText","好，我们用手语聊。")
        XCTAssertTrue(button("camera.view").isSelected)
        scrollFor(button("finishDialogue"))
        tap(button("finishDialogue"))
        XCTAssertTrue(label("completedPair").waitForExistence(timeout:3))
        scrollFor(button("nextDialogue"))
        shot("myReply")
        tap(button("nextDialogue"))
        waitLabel("roleText","你可以打字吗？")
        tab("探索")
        XCTAssertEqual(start.value as? String,"1 / 100")
        tap(button("language"))
        tap(button("CSL · 中国手语"))
        XCTAssertEqual(start.value as? String,"0 / 100")
    }
}

extension FlowTests {
    func testConversation() {
        launch()
        tab("交流")
        tap(button("quick.0"))
        tap(button("showMessage"))
        waitLabel("boardText","你更喜欢怎么交流？")
        shot("messageBoard")
        tap(button("rotateBoard"))
        XCTAssertTrue(button("rotateBoard").isSelected)
        shot("rotated")
        tap(button("reply"))
        XCTAssertTrue(button("lastLine").waitForExistence(timeout:5))
        let text=app.descendants(matching:.any).matching(identifier:"message").firstMatch
        tap(text)
        text.typeText("Typing is good.")
        tap(button("showMessage"))
        waitLabel("boardText","Typing is good.")
        tap(button("closeBoard"))
        XCTAssertTrue(button("lastLine").waitForExistence(timeout:5))
        XCTAssertTrue(button("lastLine").label.contains("Typing is good."))
        XCTAssertTrue(button("earlierLine").label.contains("你更喜欢怎么交流？"))
        shot("replyHistory")
        tap(button("endChat"))
        tap(button("confirmEndChat"))
        XCTAssertTrue(button("quick.0").waitForExistence(timeout:4))
        XCTAssertFalse(button("lastLine").exists)
        XCTAssertFalse(button("earlierLine").exists)
    }
}

extension FlowTests {
    func testForegroundAndPlayback() {
        launch()
        tap(button("camera.pair"))
        tap(button("play"))
        waitLabel("word","你")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for:.runningBackground,timeout:6) || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(button("play").waitForExistence(timeout:6))
        XCTAssertEqual(button("play").label,"播放")
        XCTAssertTrue(button("camera.pair").isSelected)
        tap(button("camera.view"))
        tap(button("repeat3"))
        XCTAssertTrue(label("countdown").waitForExistence(timeout:3))
        tab("探索")
        tab("练习")
        XCTAssertEqual(button("play").label,"播放")
        XCTAssertFalse(label("countdown").exists)
        shot("backToLesson")
    }
}

extension FlowTests {
    func testBothStudios() {
        launch()
        tap(button("language"))
        tap(button("CSL · 中国手语"))
        query("water")
        waitLabel("word","水")
        tap(button("settings"))
        for tool in ["original3D","original2D"] {
            XCTAssertTrue(button("settingsDone").waitForExistence(timeout:4))
            scrollFor(button(tool))
            tap(button(tool))
            XCTAssertTrue(button("studioDone").waitForExistence(timeout:5))
            let web=app.webViews.firstMatch
            XCTAssertTrue(web.waitForExistence(timeout:14))
            let text=web.staticTexts.matching(NSPredicate(format:"label CONTAINS[c] '水' OR label CONTAINS[c] 'water'")).firstMatch
            XCTAssertTrue(text.waitForExistence(timeout:10))
            shot(tool)
            tap(button("studioDone"))
        }
        tap(button("settingsDone"))
        waitLabel("word","水")
        XCTAssertEqual(button("language").value as? String,"CSL")
    }
}

extension FlowTests {
    func testInspectActionFromSteps() {
        launch()
        let row=button("part.2")
        scrollFor(row)
        shot("deepSteps")
        tap(row)
        shot("returnToHands")
        let stage=app.otherElements["stage"].firstMatch
        XCTAssertTrue(stage.exists)
        XCTAssertGreaterThanOrEqual(stage.frame.minY,0,"The selected sign must be on screen")
        XCTAssertLessThan(stage.frame.maxY,app.frame.maxY-90)
        XCTAssertTrue(button("play").isHittable)
        XCTAssertEqual(button("play").label,"播放")
        tap(button("zoomMenu"))
        shot("zoomOptions")
        tap(button("放大"))
        if !button("还原视角和缩放").exists { tap(button("zoomMenu")) }
        tap(button("还原视角和缩放"))
        shot("zoomChecked")
    }
}

extension FlowTests {
    func testCompleteThreeTurns() {
        launch()
        query("hello")
        waitLabel("word","你好")
        tap(button("repeat3"))
        let status=label("countdown")
        XCTAssertTrue(status.waitForExistence(timeout:4))
        XCTAssertTrue(status.label.hasPrefix("准备"))
        shot("timerReady")
        for n in 1...3 {
            waitLabel("countdown","第 \(n) / 3 遍",timeout:10)
            let response=NSPredicate(format:"label BEGINSWITH %@", "轮到你了")
            XCTAssertEqual(XCTWaiter.wait(for:[XCTNSPredicateExpectation(predicate:response,object:status)],timeout:7),.completed)
            if n==1 { shot("yourTurn") }
        }
        waitLabel("countdown","已完成 3 次跟练",timeout:8)
        shot("threeDone")
        XCTAssertTrue(status.waitForNonExistence(timeout:6),"The completion toast must yield the word to the learner")
        waitLabel("word","你好")
        XCTAssertEqual(button("play").label,"重播")
        XCTAssertEqual(button("repeat3").label,"跟练三次")
        shot("timerReset")
    }
}

extension FlowTests {
    func testConfirmBeforeClearingPractice() {
        launch()
        query("water")
        tap(button("settings"))
        app.swipeUp()
        let clear=button("clearAllPractice")
        scrollFor(clear)
        XCTAssertTrue(clear.isEnabled)
        tap(clear)
        let confirm=button("confirmAllPractice")
        XCTAssertTrue(confirm.waitForExistence(timeout:4))
        shot("clearPrompt")
        tap(button("cancelClear"))
        XCTAssertTrue(clear.isEnabled)
        tap(clear)
        tap(confirm)
        XCTAssertFalse(clear.isEnabled)
        tap(button("settingsDone"))
        waitLabel("word","水")
    }
}

extension FlowTests {
    func testLongPhraseLeavesTimeToSign() {
        launch()
        tap(button("repeat3"))
        let status=label("countdown")
        waitLabel("countdown","第 1 / 3 遍",timeout:9)
        let predicate=NSPredicate(format:"label BEGINSWITH %@", "轮到你了")
        XCTAssertEqual(XCTWaiter.wait(for:[XCTNSPredicateExpectation(predicate:predicate,object:status)],timeout:17),.completed)
        let seconds=Int(status.label.filter(\.isNumber)) ?? 0
        shot("longWait")
        XCTAssertGreaterThan(seconds,4,"A 7.8 s phrase needs more than four seconds")
        tap(button("doneTurn"))
        waitLabel("countdown","第 2 / 3 遍",timeout:3)
        tap(button("repeat3"))
        XCTAssertFalse(status.exists)
        XCTAssertEqual(button("play").label,"播放")
    }
}

extension FlowTests {
    func testStudyHandsAndFaceTogether() {
        launch()
        let both=button("faceBeside")
        tap(both)
        XCTAssertTrue(both.isSelected)
        XCTAssertTrue(button("portrait").isHittable)
        let x=button("portrait").frame.midX
        XCTAssertGreaterThan(x,app.frame.width*0.60)
        waitLabel("word","水")
        shot("handAndFace")
        tap(button("portrait"))
        shot("cueDetail")
        tap(button("portrait"))
        XCTAssertTrue(both.isSelected)
        tap(button("camera.pair"))
        XCTAssertFalse(both.exists)
        XCTAssertLessThan(button("portrait").frame.midX,app.frame.width*0.35)
        tap(button("camera.face"))
        XCTAssertTrue(both.isSelected)
        tap(button("restart"))
        waitLabel("word","你")
        tap(button("play"))
        shot("watchFriend")
        tap(both)
        XCTAssertFalse(both.isSelected)
    }
}

extension FlowTests {
    func testHandoffFromLesson() {
        launch()
        let field=app.textFields["phrase"].firstMatch
        tap(field)
        tap(button("clearQuery"))
        let phrase="Gate B12 at 4:30?"
        field.typeText(phrase)
        tap(button("showDraft"))
        waitLabel("boardText",phrase)
        shot("fromSearch")
        tap(button("reply"))
        let last=button("lastLine")
        XCTAssertTrue(last.waitForExistence(timeout:5))
        XCTAssertTrue(last.label.contains(phrase))
        XCTAssertEqual(button("speaker").label,"朋友来写")
        shot("friendReply")
        let message=app.descendants(matching:.any).matching(identifier:"message").firstMatch
        tap(message)
        message.typeText("Yes!")
        tap(button("showMessage"))
        waitLabel("boardText","Yes!")
        tap(button("closeBoard"))
        tab("练习")
        waitLabel("word","水")
        XCTAssertEqual(field.value as? String,phrase)
    }
}

extension FlowTests {
    /// A single user journey, also used to make a silent Simulator walkthrough.
    func testGuidedLesson() {
        launch()
        waitLabel("word","水")
        shot("guideStart")
        Thread.sleep(forTimeInterval:1.8)
        tap(button("faceBeside"))
        tap(button("play"))
        waitLabel("word","喝",timeout:11)
        waitLabel("word","水",timeout:7)
        XCTAssertTrue(button("liveCue").label.contains("现在"))
        tap(button("liveCue"))
        shot("guideCue")
        tap(button("portrait"))
        Thread.sleep(forTimeInterval:1)
        tap(button("portrait"))
        tap(button("camera.pair"))
        tap(button("restart"))
        waitLabel("word","喝",timeout:11)
        waitLabel("word","水",timeout:7)
        tap(button("liveCue"))
        shot("guidePair")
        tap(button("camera.face"))
        tap(button("language"))
        tap(button("CSL · 中国手语"))
        XCTAssertEqual(button("language").value as? String,"CSL")
        tap(button("play"))
        waitLabel("word","水",timeout:14)
        shot("guideCSL")
        tab("探索")
        Thread.sleep(forTimeInterval:1)
        tab("复习")
        tap(button("quiz.expression"))
        XCTAssertFalse(label("word").exists)
        XCTAssertTrue(button("answerReveal").isHittable)
        tap(button("answerReveal"))
        tap(button("compare.face.0"))
        waitLabel("word","水")
        Thread.sleep(forTimeInterval:1)
        tap(button("compare.face.1"))
        waitLabel("word","水")
        Thread.sleep(forTimeInterval:1.8)
        shot("guideEnd")
        Thread.sleep(forTimeInterval:0.7)
    }
}

extension FlowTests {
    func testPauseAndChooseClip() {
        launch()
        query("pork katsu curry rice")
        tap(button("spellMenu"))
        XCTAssertTrue(button("spell.1").waitForExistence(timeout:4))
        XCTAssertTrue(button("spell.1").label.contains("CUTLET"))
        tap(button("clipCancel"))
        XCTAssertTrue(button("spellMenu").waitForExistence(timeout:5))
        XCTAssertEqual(button("play").label,"播放")
        XCTAssertFalse(button("exitExcerpt").exists)
        tap(button("spellMenu"))
        tap(button("spell.1"))
        XCTAssertTrue(button("exitExcerpt").waitForExistence(timeout:5))
        XCTAssertEqual(button("rate").value as? String,"0.5×")
        tap(button("exitExcerpt"))
        XCTAssertEqual(button("rate").value as? String,"1×")
        query("I want to drink water")
        let action=button("transition")
        scrollFor(action)
        tap(action)
        XCTAssertTrue(button("boundary.2").waitForExistence(timeout:4))
        shot("joinPicker")
        tap(button("boundary.2"))
        XCTAssertTrue(button("endTransition").waitForExistence(timeout:5))
        XCTAssertEqual(button("rate").value as? String,"0.5×")
        XCTAssertTrue(button("camera.pair").isSelected)
        let end=button("endTransition")
        scrollFor(end)
        tap(end)
        XCTAssertTrue(end.waitForNonExistence(timeout:4))
        XCTAssertEqual(button("rate").value as? String,"1×")
    }
}

extension FlowTests {
    func testExploreAdaptation() {
        launch(["-StudyEnglish"])
        tab("Explore")
        defer { XCUIDevice.shared.orientation = .portrait }
        let search=app.textFields["exploreSearch"].firstMatch
        let first=button("startDialogue")
        XCTAssertTrue(search.waitForExistence(timeout:4))
        XCTAssertTrue(first.waitForExistence(timeout:5))
        shot("dialoguePortrait")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(search.waitForExistence(timeout:5))
        shot("dialogueWide")
        XCTAssertTrue(search.isHittable)
        let controls=app.scrollViews["exploreContent"].firstMatch
        XCTAssertTrue(controls.waitForExistence(timeout:3))
        XCTAssertGreaterThan(controls.frame.height,175)
        // The floating system tab bar overlaps the bottom of the scroll view.
        let list=controls.frame
        let bottom=app.tabBars.firstMatch.frame.minY
        let area=CGRect(x:list.minX,y:list.minY,width:list.width,height:min(list.maxY,bottom)-list.minY)
        let start=controls.coordinate(withNormalizedOffset:CGVector(dx:0.14,dy:(area.height-20)/list.height))
        let end=controls.coordinate(withNormalizedOffset:CGVector(dx:0.14,dy:0.09))
        for _ in 0..<3 {
            if first.exists && first.frame.intersection(area).height>100 && first.isHittable { break }
            start.press(forDuration:0.12,thenDragTo:end,withVelocity:.slow,thenHoldForDuration:0.22)
        }
        shot("dialogueWideScrolled")
        XCTAssertTrue(first.waitForExistence(timeout:5))
        let visible=area.intersection(first.frame)
        XCTAssertGreaterThan(visible.height,60)
        XCTAssertTrue(first.isHittable)
        first.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:(visible.midY-first.frame.minY)/first.frame.height)).tap()
        XCTAssertTrue(button("play").waitForExistence(timeout:5))
    }
}

extension FlowTests {
    func testReadQuizControls() {
        launch(["-StudyEnglish"])
        tab("Review")
        scrollFor(button("quiz.phrase"),steps:10)
        XCTAssertLessThan(button("quiz.phrase").frame.height,225,"Give long titles enough room to wrap by word.")
        shot("readButtons")
        scrollFor(button("quiz.expression"),up:false,steps:8)
        tap(button("quiz.expression"))
        XCTAssertTrue(button("quizClose").waitForExistence(timeout:5))
        shot("readQuestion")
        scrollFor(button("answerReveal"),steps:10)
        shot("readChoices")
        tap(button("answerReveal"))
        scrollFor(button("compare.face.0"),steps:10)
        XCTAssertLessThan(button("compare.face.0").frame.height,100)
        shot("readComparison")
        tap(button("compare.face.0"))
        XCTAssertTrue(button("compare.face.0").isSelected)
        scrollFor(button("nextRound"),steps:6)
        XCTAssertLessThan(button("nextRound").frame.height,100)
        shot("readActions")
        tap(button("nextRound"))
        XCTAssertTrue(button("quizClose").isHittable)
        tap(button("quizClose"))
        XCTAssertTrue(app.tabBars.buttons["Review"].waitForExistence(timeout:4))
    }
}

extension FlowTests {
    func testDistinctSearchOptions() {
        launch(["-StudyEnglish"])
        tab("Explore")
        let search=app.textFields["exploreSearch"].firstMatch
        tap(search)
        search.typeText("burger")
        let burger=button("entry.sign.hamburger")
        XCTAssertTrue(burger.waitForExistence(timeout:4))
        shot("searchBurger")
        XCTAssertFalse(button("entry.menu.hamburger").exists)
        tap(burger)
        waitLabel("word","Hamburger")
        let input=app.textFields["phrase"].firstMatch
        tap(input)
        tap(button("clearQuery"))
        input.typeText("when")
        let usage=button("entry.daily.when")
        XCTAssertTrue(usage.waitForExistence(timeout:4))
        XCTAssertTrue(button("entry.sign.when").exists)
        shot("searchWhen")
        tap(usage)
        waitLabel("word","When")
        XCTAssertTrue(button("liveCue").waitForExistence(timeout:5))
        shot("searchCue")
    }
}

extension FlowTests {
    func testTwoWayRecall() {
        launch()
        waitLabel("word","水")
        scrollFor(button("save"))
        tap(button("save"))
        tab("复习")
        let read=button("recall.read")
        scrollFor(read)
        shot("recallStart")
        tap(read)
        XCTAssertTrue(button("revealCard").waitForExistence(timeout:5))
        XCTAssertFalse(label("word").exists)
        XCTAssertFalse(label("recallText").exists)
        XCTAssertFalse(button("liveCue").exists)
        shot("recallMask")
        tap(button("revealCard"))
        waitLabel("recallText","你想喝水吗？")
        XCTAssertTrue(button("recallAgain").isHittable)
        shot("recallReveal")
        tap(button("recallAgain"))
        XCTAssertTrue(button("recallMissed").waitForExistence(timeout:4))
        shot("recallEnd")
        tap(button("recallMissed"))
        XCTAssertTrue(button("revealCard").waitForExistence(timeout:5))
        XCTAssertFalse(label("word").exists)
        tap(button("revealCard"))
        XCTAssertTrue(button("recallKnown").waitForExistence(timeout:5))
        XCTAssertTrue(button("recallKnown").isHittable)
        tap(button("recallKnown"))
        tap(button("undoCard"))
        XCTAssertTrue(button("recallKnown").waitForExistence(timeout:5))
        XCTAssertTrue(button("recallKnown").isHittable)
        tap(button("recallKnown"))
        tap(button("recallFlip"))
        waitLabel("recallText","你想喝水吗？")
        XCTAssertFalse(button("play").exists)
        shot("recallMyTurn")
        tap(button("revealCard"))
        XCTAssertTrue(button("play").waitForExistence(timeout:6))
        XCTAssertTrue(button("camera.view").isSelected)
        XCTAssertTrue(button("recallKnown").waitForExistence(timeout:5))
        XCTAssertTrue(button("recallKnown").isHittable)
        tap(button("recallKnown"))
        tap(button("recallFlip"))
        XCTAssertTrue(button("revealCard").waitForExistence(timeout:5))
        XCTAssertFalse(label("recallText").exists)
        tap(button("recallClose"))
        tab("练习")
        waitLabel("word","水")
        XCTAssertTrue(button("save").isSelected)
    }
}

extension FlowTests {
    /// Detect the actual displayed hand, even when JS reports ready and the
    /// native word, navigation and face overlay have already appeared.
    /// The isolated launch uses a fixed default material on a dark green stage.
    private func handCoverage(_ image: CGImage) throws -> [Double] {
        let size = 120
        var pixels = [UInt8](repeating:0, count:size*size*4)
        try pixels.withUnsafeMutableBytes { bytes in
            let context = try XCTUnwrap(CGContext(data:bytes.baseAddress, width:size, height:size,
                bitsPerComponent:8, bytesPerRow:size*4, space:CGColorSpaceCreateDeviceRGB(),
                bitmapInfo:CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in:CGRect(x:0,y:0,width:size,height:size))
        }
        // Ignore the word, expression avatar and controls around the edges.
        return [24..<60,60..<96].map { band in
            var warm = 0
            for y in band {
                for x in 24..<96 {
                    let i = (y*size+x)*4
                    let r = Int(pixels[i]), g = Int(pixels[i+1]), b = Int(pixels[i+2])
                    if r > g+22 && r > b+28 { warm += 1 }
                }
            }
            return Double(warm) / Double(band.count*72)
        }
    }

    func testVisibleHandsOnScreen() throws {
        launch()
        waitLabel("word","水")
        let stage = app.otherElements["stage"].firstMatch
        XCTAssertTrue(stage.waitForExistence(timeout:4))
        for view in ["view","face","pair"] {
            let camera = button("camera."+view)
            if !camera.isSelected { tap(camera) }
            XCTAssertTrue(camera.isSelected)
            let limit = Date().addingTimeInterval(4)
            var coverage = [Double]()
            repeat {
                let image = try XCTUnwrap(stage.screenshot().image.cgImage)
                coverage = try handCoverage(image)
                if coverage.allSatisfy({ $0 > 0.015 }) { break }
                RunLoop.current.run(until:Date().addingTimeInterval(0.18))
            } while Date() < limit
            shot("visible-"+view)
            XCTAssertTrue(coverage.allSatisfy({ $0 > 0.015 }),"Empty hand region in \(view), coverage \(coverage)")
        }
    }
}

extension FlowTests {
    func testSmartMatchAndCompare() {
        launch()
        query("I hope it keeps raining.")
        XCTAssertTrue(label("matchSummary").waitForExistence(timeout:6))
        shot("smartRain")
        tap(button("matchToggle"))
        XCTAssertFalse(label("matchSummary").exists)
        tap(button("matchToggle"))
        XCTAssertTrue(label("matchSummary").waitForExistence(timeout:6))
        query("water")
        waitLabel("word","水")
        XCTAssertFalse(button("matchToggle").exists)
    }
}

extension FlowTests {
    func testSpanishDemonstrator() {
        launch(["-StudySpanish"])
        waitLabel("word","Agua")
        tap(button("settings"))
        tap(button("Mujer"))
        shot("SpanishPreferences")
        tap(button("settingsDone"))
        waitLabel("word","Agua")
        shot("Spanish")
        query("Espero que siga lloviendo")
        XCTAssertTrue(label("matchSummary").waitForExistence(timeout:6))
        shot("SpanishRain")
        query("agua")
        waitLabel("word","Agua")
    }
    func testTraditionalChinese() {
        launch(["-StudyTraditional"])
        waitLabel("word","水")
        shot("Traditional")
        tap(button("settings"))
        tap(button("女生"))
        tap(button("settingsDone"))
        query("water")
        waitLabel("word","水")
    }
}

extension FlowTests {
    func testDirectionAndNewTerms() {
        launch(["-StudyChinese","-ExampleDirection"])
        tap(button("submit"))
        let choice=button("alternativeMeaning")
        XCTAssertTrue(choice.waitForExistence(timeout:6))
        XCTAssertTrue(label("matchSummary").label.contains("向下"))
        shot("downPerson")
        tap(choice)
        XCTAssertTrue(label("matchSummary").wait(for:\.label,toEqual:"我 · 希望 · 能 · 下雨 · 继续",timeout:3) ||
                      label("matchSummary").label.contains("雨"))
        shot("downRain")
        query("water")
        waitLabel("word","水")
        XCTAssertFalse(choice.exists)
        XCTAssertFalse(button("revisePhrase").exists)
    }
}

extension FlowTests {
    func testRephraseSuggestion() {
        launch(["-StudyChinese","-ExampleWordReview"])
        tap(app.textFields["phrase"].firstMatch)
        tap(button("asTyped"))
        XCTAssertTrue(label("firstSupport").waitForExistence(timeout:6))
        XCTAssertTrue(label("firstSupport").label.contains("XIAO LIN"))
        shot("wordCheck")
        tap(button("revisePhrase"))
        let alert=app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout:4))
        XCTAssertEqual(alert.textFields.firstMatch.value as? String,"小林想吃麻辣烫")
        tap(alert.buttons["取消"])
        query("tea")
        waitLabel("word","茶")
        XCTAssertFalse(button("revisePhrase").exists)
    }
}

extension FlowTests {
    func testOutingMeanings() {
        launch(["-StudyChinese","-ExampleOuting"])
        tap(app.textFields["phrase"].firstMatch)
        tap(button("asTyped"))
        XCTAssertTrue(button("outing.walk").waitForExistence(timeout:7))
        XCTAssertTrue(button("outing.social").isSelected)
        XCTAssertFalse(button("revisePhrase").exists)
        shot("outingTogether")
        tap(button("outing.walk"))
        XCTAssertTrue(button("outing.walk").wait(for:\.isSelected,toEqual:true,timeout:5))
        XCTAssertTrue(label("matchSummary").label.contains("走路"))
        XCTAssertEqual(app.textFields["phrase"].firstMatch.value as? String,"什么时候可以出去转一转")
        shot("outingWalk")
        tap(button("outing.social"))
        XCTAssertTrue(button("outing.social").wait(for:\.isSelected,toEqual:true,timeout:5))
        query("tea")
        waitLabel("word","茶")
        XCTAssertFalse(button("outing.walk").exists)
    }
}

extension FlowTests {
    func testCoffeePhrasePractice() {
        launch(["-StudyChinese","-ExampleCoffee"])
        tap(app.textFields["phrase"].firstMatch)
        tap(button("asTyped"))
        XCTAssertTrue(button("phrase.0").waitForExistence(timeout:8))
        XCTAssertTrue(button("phrase.1").label.contains("一起喝咖啡"))
        shot("coffeeLesson")
        tap(button("phrase.1"))
        XCTAssertTrue(button("phrase.1").wait(for:\.isSelected,toEqual:true,timeout:5))
        tap(button("phrase.2"))
        XCTAssertTrue(button("phrase.2").wait(for:\.isSelected,toEqual:true,timeout:5))
        shot("coffeeTopic")
        tap(button("matchToggle"))
        XCTAssertTrue(button("phrase.2").waitForNonExistence(timeout:5))
        tap(button("matchToggle"))
        XCTAssertTrue(button("phrase.1").waitForExistence(timeout:5))
        query("tea")
        waitLabel("word","茶")
        XCTAssertFalse(button("phrase.1").exists)
    }
}
