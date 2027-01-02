import Foundation
import CryptoKit

/// Keep the original studio byte-for-byte intact. Its native lesson uses the same
/// hand poses with a narrower shot for movements that park the left hand below view.
/// The native practice timer also gives the learner time to repeat the entire phrase.
/// All anchors are pinned to the audited asset. Unknown versions use the original.
enum PracticePage {
    private struct Mapping: Decodable {
        let before: String
        let after: String
    }
    private struct Recipe: Decodable {
        let source: String
        let replacements: [Mapping]
    }
    private static let prepared: Data? = {
        guard let source=Bundle.main.url(forResource:"Signloom-Hands",withExtension:"html",subdirectory:"Engine"),
              let recipe=Bundle.main.url(forResource:"PracticeAdjustments",withExtension:"json",subdirectory:"Engine"),
              let settings=try? Data(contentsOf:recipe),
              let edits=try? JSONDecoder().decode(Recipe.self,from:settings),
              var html=try? Data(contentsOf:source,options:.mappedIfSafe),
              SHA256.hash(data:html).map({ String(format:"%02x",$0) }).joined()==edits.source else { return nil }
        var changes=[(Range<Data.Index>,Data)]()
        for rule in edits.replacements {
            let before=Data(rule.before.utf8)
            guard let range=html.range(of:before),
                  html.range(of:before,in:range.upperBound..<html.endIndex)==nil else { return nil }
            changes.append((range,Data(rule.after.utf8)))
        }
        for (range,replacement) in changes.sorted(by:{ $0.0.lowerBound > $1.0.lowerBound }) {
            html.replaceSubrange(range,with:replacement)
        }
        return html
    }()
    static func lesson() -> Data? { prepared }
}
