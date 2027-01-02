import Foundation

// Intentionally separate from Profile. No Codable conformance or storage path.
struct TalkPad {
    struct Line: Identifiable, Equatable {
        let id: UUID
        let byMe: Bool
        let text: String
    }
    var message = ""
    private(set) var byMe = true
    private var otherDraft = ""
    var hasDraft: Bool { !message.isEmpty || !otherDraft.isEmpty }
    private(set) var lines = [Line]()
    var trimmed: String { message.trimmingCharacters(in:.whitespacesAndNewlines) }
    mutating func switchSpeaker() {
        let previous=message
        message=otherDraft
        otherDraft=previous
        byMe.toggle()
    }
    mutating func show() -> Line? {
        let text=trimmed
        guard !text.isEmpty else { return nil }
        let line=Line(id:UUID(),byMe:byMe,text:text)
        lines.insert(line,at:0)
        if lines.count>12 { lines.removeLast() }
        message=""
        return line
    }
    mutating func reply(to line: Line) {
        if !lines.contains(where: { $0.id==line.id }) {
            lines.insert(line,at:0)
            if lines.count>12 { lines.removeLast() }
        }
        if byMe==line.byMe { switchSpeaker() }
    }
    mutating func end() { self=TalkPad() }
}
