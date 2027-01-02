import XCTest
@testable import Signloom

final class PackageTests: XCTestCase {
    func testBundledRenderersExist() throws {
        for name in ["Signloom-Hands","Signloom"] {
            let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "html", subdirectory: "Engine"))
            let count = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
            XCTAssertGreaterThan(count ?? 0, 12_000_000)
        }
    }
}

extension PackageTests {
    func testIconsAndManifest() throws {
        let main=Bundle.main
        let icon=try XCTUnwrap(main.object(forInfoDictionaryKey:"CFBundleIcons") as? [String:Any])
        let variant=try XCTUnwrap(icon["CFBundlePrimaryIcon"] as? [String:Any])
        XCTAssertEqual(variant["CFBundleIconName"] as? String,"AppIcon")
        let manifest=try XCTUnwrap(main.url(forResource:"PrivacyInfo",withExtension:"xcprivacy"))
        let values=try XCTUnwrap(PropertyListSerialization.propertyList(from:Data(contentsOf:manifest),format:nil) as? [String:Any])
        XCTAssertEqual(values["NSPrivacyTracking"] as? Bool,false)
        XCTAssertEqual((values["NSPrivacyCollectedDataTypes"] as? [Any])?.count,0)
        XCTAssertNil(main.object(forInfoDictionaryKey:"NSMicrophoneUsageDescription"))
        XCTAssertNil(main.object(forInfoDictionaryKey:"NSCameraUsageDescription"))
        XCTAssertNil(main.object(forInfoDictionaryKey:"NSAppTransportSecurity"))
    }
}

extension PackageTests {
    func testCameraMatchesEmbeddedRenderer() throws {
        let data=try XCTUnwrap(PracticePage.lesson())
        XCTAssertNotNil(data.range(of:Data("mobileOffstage".utf8)))
        let source=try XCTUnwrap(Bundle.main.url(forResource:"Signloom-Hands",withExtension:"html",subdirectory:"Engine"))
        XCTAssertNil(try Data(contentsOf:source).range(of:Data("mobileOffstage".utf8)))
    }
}

extension PackageTests {
    func testEngineAcceptsDevicePathAliasAndRejectsOtherPages() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory:true)
        try fm.createDirectory(at:dir,withIntermediateDirectories:true)
        defer { try? fm.removeItem(at:dir) }
        let resource = dir.appendingPathComponent("Signloom-Hands.html")
        try Data("local".utf8).write(to:resource)
        let alias = dir.appendingPathComponent("link",isDirectory:true)
        try fm.createSymbolicLink(at:alias,withDestinationURL:dir)
        let aliased = alias.appendingPathComponent(resource.lastPathComponent)
        XCTAssertTrue(EnginePage.matches(resource, resource:resource))
        XCTAssertTrue(EnginePage.matches(aliased, resource:resource))
        XCTAssertTrue(EnginePage.matches(resource, resource:aliased))
        let withFragment = try XCTUnwrap(URL(string:aliased.absoluteString+"#cn:water"))
        XCTAssertTrue(EnginePage.matches(withFragment, resource:resource))
        let other = dir.appendingPathComponent("other").appendingPathComponent(resource.lastPathComponent)
        XCTAssertFalse(EnginePage.matches(other, resource:resource))
        XCTAssertFalse(EnginePage.matches(dir.appendingPathComponent("Signloom.html"), resource:resource))
        XCTAssertFalse(EnginePage.matches(URL(string:"https://example.org/Signloom-Hands.html"), resource:resource))
        XCTAssertFalse(EnginePage.matches(URL(string:"file://example.org"+resource.path),resource:resource))
        XCTAssertFalse(EnginePage.matches(nil,resource:resource))
        XCTAssertFalse(EnginePage.matches(resource,resource:nil))
    }

    func testPrivateVarSpellingWhenFileExists() throws {
        // A simulator has its own data directory under /Users; check a real /var alias as well.
        let raw = URL(fileURLWithPath:"/private/var")
        let short = URL(fileURLWithPath:"/var")
        XCTAssertTrue(EnginePage.matches(raw,resource:raw))
        if raw.resolvingSymlinksInPath().path == short.resolvingSymlinksInPath().path {
            XCTAssertTrue(EnginePage.matches(short,resource:raw))
            XCTAssertTrue(EnginePage.matches(raw,resource:short))
        }
    }
}
