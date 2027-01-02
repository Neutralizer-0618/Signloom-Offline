// Optional rebuild tool, used only for the lexical data asset. Usage in Docs/Continuity.md.
import Foundation
for n:UInt32 in Array(0x3400...0x4DBF) + Array(0x4E00...0x9FFF) + [0x20BB7] {
    guard let u=UnicodeScalar(n) else { continue }
    let text=String(u)
    guard let pronounced=text.applyingTransform(.mandarinToLatin,reverse:false) else { continue }
    if n == 0x20BB7 { print(text,"JI"); continue }
    let s = String(pronounced.precomposedStringWithCanonicalMapping.map { "üǖǘǚǜ".contains($0) ? Character("v") : $0 })
    let latin=s.folding(options:.diacriticInsensitive,locale:Locale(identifier:"zh-Hans")).uppercased()
    if !latin.isEmpty, latin.utf8.allSatisfy({(65...90).contains($0)}) {
        print(text,latin)
    }
}
