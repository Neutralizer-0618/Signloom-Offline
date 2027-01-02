import XCTest
@testable import Signloom

final class LibraryTests: XCTestCase {
    let library = Library.shared
    func testAllEntries() {
        XCTAssertEqual(library.entries.count, 3532)
        XCTAssertEqual(library.entries.count,library.byID.count)
        for (lang,count) in [(SignLanguage.asl,376),(SignLanguage.csl,263)] {
            let items = library.list(lang,.sign)
            XCTAssertEqual(items.filter { $0.coverage(lang) == .direct }.count,count)
            XCTAssertEqual(items.filter { $0.coverage(lang) == .digit }.count,10)
            XCTAssertEqual(items.filter { $0.coverage(lang) == .letter }.count,lang == .asl ? 26 : 32)
            XCTAssertEqual(library.list(lang,.daily).count,244)
            XCTAssertEqual(library.list(lang,.menu).count,165)
            XCTAssertEqual(library.list(lang,.scene).count,100)
            XCTAssertEqual(library.list(lang,.face).count,lang == .asl ? 64 : 22)
            XCTAssertEqual(library.contrasts(in:lang).count,lang == .asl ? 31 : 10)
            for item in library.list(lang,.scene) {
                XCTAssertTrue(item.reply == false)
                let response=item.pairID.flatMap { library.byID[$0] }
                XCTAssertEqual(response?.reply,true)
                XCTAssertEqual(response?.pairID,item.id)
            }
        }
    }
    func testSearch() {
        XCTAssertTrue(library.search("咖喱猪排饭",language:.asl).first?.coverage(.asl).includesSpelling == true)
        XCTAssertFalse(library.search("water",language:.csl).isEmpty)
        XCTAssertEqual(library.search(" WaＴer!",language:.asl).first?.signID,"water")
        XCTAssertTrue(library.search("谢谢",language:.csl).contains { $0.signID=="cn:thanks" })
        XCTAssertTrue(library.search("咖喱",language:.asl,directOnly:true).allSatisfy { !$0.coverage(.asl).includesSpelling })
        XCTAssertTrue(library.search("",language:.csl).isEmpty)
    }
}

extension LibraryTests {
    func testSearchMergesOnlyProvenEquivalents() throws {
        let source=try XCTUnwrap(Bundle.main.url(forResource:"SearchMap",withExtension:"json",subdirectory:"Engine"))
        let map=try JSONDecoder().decode([String:[String:String]].self,from:Data(contentsOf:source))
        for (lang,expected) in [(SignLanguage.asl,146),(.csl,71)] {
            let localeMap=try XCTUnwrap(map[lang.rawValue])
            XCTAssertEqual(localeMap.count,expected)
            for (id,sign) in localeMap {
                let item=try XCTUnwrap(library.byID[id])
                let target=try XCTUnwrap(library.byID[sign])
                XCTAssertEqual(target.language,lang)
                XCTAssertEqual(item.coverage(lang),.direct)
                XCTAssertNil(item.pairID)
                XCTAssertTrue(library.list(lang,item.shelf).contains(item))
                for q in [item.zh,item.en] {
                    let hits=library.search(q,language:lang,limit:12)
                    XCTAssertEqual(hits.filter { $0.id == sign }.count,1,q)
                    XCTAssertFalse(hits.contains(item),q)
                    XCTAssertEqual(hits.count,Set(hits.map(\.id)).count)
                }
            }
        }
        let burger=library.search("burger",language:.asl)
        XCTAssertEqual(burger.first?.id,"sign.hamburger")
        XCTAssertFalse(burger.contains { $0.id=="menu.hamburger" })
        XCTAssertTrue(library.search("burger",language:.csl).contains { $0.id=="menu.hamburger" })
        XCTAssertFalse(library.search("burger",language:.csl,directOnly:true).contains { $0.id=="menu.hamburger" })
        XCTAssertEqual(library.search("burger",language:.asl,limit:1).count,1)
        XCTAssertTrue(library.search("burger",language:.asl,limit:0).isEmpty)
    }
    func testSearchPreservesCueVariantsAndReplies() {
        for (lang,q,a,b) in [(SignLanguage.asl,"什么时候","sign.when","daily.when"),
                             (.asl,"fingerspell","sign.spell","daily.spell"),
                             (.csl,"告诉","sign.cn:tell","daily.tell")] {
            let hits=Set(library.search(q,language:lang).map(\.id))
            XCTAssertTrue(hits.contains(a) && hits.contains(b))
        }
        for lang in SignLanguage.allCases {
            for key in ["turn.0","turn.1","face.0","face.1"] {
                guard let row=library.byID[key] else { return XCTFail("Missing lesson \(key)") }
                XCTAssertTrue(library.search(row.en,language:lang).contains(row))
            }
        }
    }
}

extension LibraryTests {
    func testExpandedSearchAndCoverage() {
        for lang in SignLanguage.allCases {
            let prefix=lang == .asl ? "" : "cn:"
            for (query,id) in [("盼望","hope"),("HOPE","hope"),("繼續","continue"),("唠唠嗑","chat"),("Hiya","hello"),("停止","stop")] {
                let hits=library.search(query,language:lang,directOnly:true)
                XCTAssertTrue(hits.contains { $0.signID==prefix+id },"\(lang) \(query)")
                XCTAssertTrue(hits.allSatisfy { $0.applies(to:lang) && !$0.coverage(lang).includesSpelling })
            }
            let phrases=library.search("我希望雨不停的下",language:lang)
            XCTAssertEqual(phrases.first?.zh,"我希望雨不停地下。")
            XCTAssertEqual(phrases.first?.coverage(lang),.sequence)
            XCTAssertEqual(library.search("accident",language:lang).first?.coverage(lang),.spelled)
            XCTAssertTrue(library.list(lang,.vocabulary,directOnly:true).isEmpty)
        }
        XCTAssertEqual(library.search("鸟",language:.asl).first?.signID,"bird")
        XCTAssertFalse(library.search("birds",language:.asl).contains { $0.signID=="chicken" })
    }
}

extension LibraryTests {
    func testDirectionAndWeatherAreSeparateResults() {
        for lang in SignLanguage.allCases {
            for (query,key) in [("我希望你可以不停地下来","down-come"),("我希望雨可以不停的下","rain-can"),
                                ("我希望你能一直下去","down-go"),("我希望妳可以不停地下來","down-come"),
                                ("I hope you can keep coming down.","down-come"),("Espero que pueda seguir lloviendo.","rain-can")] {
                let result=library.search(query,language:lang,directOnly:true,limit:1).first
                XCTAssertEqual(result?.id,"practice.daily-"+key,query)
                XCTAssertEqual(result?.coverage(lang),.sequence)
            }
        }
    }
}
