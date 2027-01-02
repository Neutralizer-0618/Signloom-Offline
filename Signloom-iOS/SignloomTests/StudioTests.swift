import XCTest
import SwiftUI
import WebKit
@testable import Signloom

@MainActor
final class StudioTests: XCTestCase {
    private func readStudio(three:Bool, app:Session) async throws -> [String:String] {
        var phase=PlayerStatus.loading
        let studio=StudioWeb(selection:StudioSelection(is3D:three,app:app),outgoing:.constant(nil),
                             status:Binding(get:{phase},set:{phase=$0}))
        let coordinator=studio.makeCoordinator()
        let view=studio.buildView(using:coordinator)
        view.frame=CGRect(x:0,y:0,width:373,height:693)
        defer { view.stopLoading();withExtendedLifetime(coordinator){} }
        let deadline=Date().addingTimeInterval(14)
        while phase == .loading && Date()<deadline { try await Task.sleep(for:.milliseconds(50)) }
        XCTAssertEqual(phase,.ready)
        let result=try await view.evaluateJavaScript("""
            (()=>{
                const $=id=>document.getElementById(id);
                const d=!!$('phrase');
                return {ids:d?[...$('sequence').children].map(b=>b.dataset.sign || 'gap').join(' '):'',lang:document.documentElement.lang,sign:d?document.querySelector('[data-lang][aria-pressed=true]').dataset.lang:$('target').value,
                        text:$(d?'phrase':'input').value, code:d?($('sequence').firstElementChild?.dataset.sign??''):$('caption').firstElementChild.innerText,
                        count:d?String($('sequence').childElementCount):$('counter').innerText.split('/')[1].trim(),
                        paused:$('play').getAttribute('aria-label'),speed:d?document.querySelector('[data-speed][aria-pressed=true]').dataset.speed:String(Number($('speed').value))};
            })()
            """)
        return try XCTUnwrap(result as? [String:String])
    }
    func testOriginalStudiosOnLetterAndSentence() async throws {
        let s=Session(storage:.init(url:nil))
        s.profile.autoplay=false
        s.profile.speed=0.5
        s.profile.ui = .en
        for lang in SignLanguage.allCases {
            s.profile.language=lang
            let id=lang == .asl ? "@A":"cn:@A"
            let a=try XCTUnwrap(s.library.byID["sign."+id])
            s.study(a)
            for three in [false,true] {
                let result=try await readStudio(three:three,app:s)
                XCTAssertEqual(result["code"],three ? id:"A","\(result)")
                XCTAssertEqual(result["count"],"1","\(result)")
                XCTAssertEqual(result["sign"],lang.rawValue)
                XCTAssertEqual(result["speed"],"0.5")
                XCTAssertEqual(result["paused"],"Play")
            }
        }
        s.profile.ui = .zh
        s.submit("我想喝水")
        for three in [false,true] {
            let result=try await readStudio(three:three,app:s)
            XCTAssertTrue(result["lang"]?.hasPrefix("zh")==true)
            XCTAssertEqual(result["sign"],"csl")
            XCTAssertEqual(result["text"],"我想喝水")
            XCTAssertEqual(result["paused"],"播放")
        }
    }
}

extension StudioTests {
    func testStudioHasTheLessonSearch() async throws {
        let app=Session(storage:.init(url:nil))
        app.profile.autoplay=false
        for language in SignLanguage.allCases {
            app.profile.language=language
            app.submit("我希望你可以不停地下来")
            let row=try await readStudio(three:true,app:app)
            let expected="me hope you can descend come continue".split(separator:" ").map{(language == .asl ? "" : "cn:")+String($0)}
            XCTAssertEqual(row["ids"],expected.joined(separator:" "))
            app.submit("小林想吃麻辣烫")
            let again=try await readStudio(three:true,app:app)
            XCTAssertTrue(again["ids"]?.contains("eat")==true)
            XCTAssertFalse(again["ids"]?.contains("gap")==true)
        }
    }
}
extension StudioTests {
    func testOutingChoiceInFullStudio() async throws {
        let app=Session(storage:.init(url:nil))
        app.profile.autoplay=false
        app.profile.ui = .zh
        var study=Study(.asl,"什么时候可以出去转一转")
        study.outingSense="walk"
        app.run(study)
        let result=try await readStudio(three:true,app:app)
        XCTAssertEqual(result["ids"],"can go walk when")
        XCTAssertEqual(result["text"],study.text)
    }
}
