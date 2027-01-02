import Foundation

struct Dialogue: Identifiable, Equatable {
    let question: Entry
    let response: Entry
    let language: SignLanguage
    var id: String { language.rawValue + ":" + question.id }

    init?(_ item: Entry, language: SignLanguage, library: Library = .shared) {
        guard item.shelf == .scene, let partnerID=item.pairID,
              let partner=library.byID[partnerID], partner.pairID==item.id,
              let reply=item.reply, partner.reply == !reply,
              item.applies(to:language), partner.applies(to:language) else { return nil }
        question=reply ? partner : item
        response=reply ? item : partner
        self.language=language
    }
}

@MainActor
extension Session {
    var currentDialogue: Dialogue? {
        active.entry.flatMap { Dialogue($0,language:language) }
    }

    func isComplete(_ pair: Dialogue) -> Bool { profile.completed.contains(pair.id) }
    func complete(_ pair: Dialogue, _ value: Bool = true) {
        guard pair.language==language else { return }
        if value { profile.completed.insert(pair.id) }
        else { profile.completed.remove(pair.id) }
    }

    // Start with communication preferences and continue unfinished conversations in the same topic.
    func path(in group: String? = nil) -> [Dialogue] {
        let all=library.list(language,.scene,group:group,directOnly:directOnly)
            .compactMap { Dialogue($0,language:language) }
        guard group==nil else { return all }
        return all.filter { $0.question.group=="沟通偏好" } + all.filter { $0.question.group != "沟通偏好" }
    }
    func upcoming(in pairs: [Dialogue], after last: Dialogue? = nil) -> Dialogue? {
        guard let last, let position=pairs.firstIndex(of:last) else {
            return pairs.first { !isComplete($0) && $0.id != last?.id }
        }
        let route=Array(pairs.dropFirst(position+1))+Array(pairs.prefix(position))
        let pending=route.filter { !isComplete($0) }
        return pending.first { $0.question.group==last.question.group } ?? pending.first
    }
    func beginTurn(_ dialogue: Dialogue, reply: Bool) {
        guard dialogue.language==language else { return }
        let line=reply ? dialogue.response : dialogue.question
        prefersAll=true
        study(line,camera:reply ? .view : .face)
    }
}
