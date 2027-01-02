import Foundation

enum RecallDirection: String, CaseIterable {
    case read, sign
    func title(_ l: Interface) -> String {
        self == .read ? l("看手猜意思","Read a sign") : l("看句子打手语","Sign it")
    }
    var icon: String { self == .read ? "eye" : "hand.raised" }
    var camera: Viewpoint { self == .read ? .face : .view }
    var opposite: Self { self == .read ? .sign : .read }
}

/// A short, local deck. Only deliberate ratings are written to Profile.
/// The page being reviewed and the generation order stay fixed for this round.
struct RecallRound {
    struct Result {
        let rating: Bool?
        let prior: SavedLesson?
        let recorded: SavedLesson?
    }
    let direction: RecallDirection
    let cards: [Study]
    var results = [Result]()
    var revealed = false
    var current: Study? { results.count < cards.count ? cards[results.count] : nil }
    var known: Int { results.filter { $0.rating==true }.count }
    var skipped: Int { results.filter { $0.rating==nil }.count }
    var retry: [Study] { zip(cards,results).compactMap { $1.rating==false ? $0 : nil } }
    var rated: [Study] { zip(cards,results).compactMap { $1.rating != nil ? $0 : nil } }
    var masked: Bool { direction == .read && !revealed }
}

@MainActor
extension Session {
    var recallSelection: [Study] {
        let available=due.map(\.lesson) + currentReviews.filter(\.favorite).map(\.lesson)
        let history=profile.rememberQueries ? profile.recent : []
        var seen=Set<String>()
        var items=[Study]()
        for item in available + history where item.language==language && !item.text.isEmpty {
            if let entry=item.entry, !entry.applies(to:language) { continue }
            if item.entryID != nil && item.entry == nil { continue }
            let key=item.outingSense == nil ? (item.entry.map { library.equivalentForPractice($0,in:language).id } ?? item.id) : item.id
            guard seen.insert(key).inserted else { continue }
            var localized=item
            localized.text=item.name(l)
            items.append(localized)
            if items.count==5 { break }
        }
        return items
    }

    var starterCards: [Study] {
        let prefix=language == .asl ? "sign." : "sign.cn:"
        return ["hello","water","thanks"].compactMap { key in
            guard let entry=library.byID[prefix+key] else { return nil }
            return Study(language,entry.title(l),entry)
        }
    }

    func beginRecall(_ direction: RecallDirection) {
        guard quiz==nil, recall==nil else { return }
        let selection=recallSelection
        let deck=selection.isEmpty ? starterCards : selection
        guard !deck.isEmpty else { return }
        rememberBeforeDrill()
        recall=RecallRound(direction:direction,cards:deck)
        tab = .learn
        presentCard()
    }

    private func presentCard() {
        player.pause()
        guard let round=recall, let item=round.current else { return }
        player.send("recognition",["blind":round.masked])
        player.send("portrait",["style":profile.showFace ? "both" : "off"])
        player.play(item,l,camera:round.direction.camera,whole:true,
                    autoplay:profile.autoplay && (round.direction == .read || round.revealed),
                    speed:profile.speed)
    }

    var cardLoaded: Bool {
        player.state == .ready && player.info.serial==player.requested && recall?.current != nil
    }
    var cardComplete: Bool {
        cardLoaded && player.info.available && !player.info.partial && !player.info.tokens.isEmpty
    }

    func revealCard() {
        guard cardComplete, let round=recall, !round.revealed else { return }
        recall?.revealed=true
        if round.direction == .sign { presentCard() }
        else {
            player.pause()
            player.send("recognition",["blind":false])
        }
    }

    func recordCard(_ grade: Bool?) {
        guard cardLoaded, var round=recall, let item=round.current else { return }
        let prior=profile.saved.first { $0.id==item.id }
        var recorded: SavedLesson?
        if let grade {
            guard cardComplete, round.revealed else { return }
            rate(item,good:grade)
            recorded=profile.saved.first { $0.id==item.id }
        }
        round.results.append(RecallRound.Result(rating:grade,prior:prior,recorded:recorded))
        round.revealed=false
        recall=round
        presentCard()
    }

    func undoCard() {
        guard var round=recall, let previous=round.results.popLast(),let item=round.current else { return }
        if let recorded=previous.recorded {
            undoReview(of:item,previous:previous.prior,recorded:recorded)
        }
        round.revealed=previous.rating != nil
        recall=round
        presentCard()
    }

    func repeatMissedCards() {
        guard let round=recall,round.current==nil,!round.retry.isEmpty else { return }
        recall=RecallRound(direction:round.direction,cards:round.retry)
        presentCard()
    }

    func flipRecallDirection() {
        // Keep these exact lessons and their order. An item due a moment ago
        // may no longer be in the automatically generated set after a rating.
        guard let round=recall,round.current==nil,!round.rated.isEmpty else { return }
        recall=RecallRound(direction:round.direction.opposite,cards:round.rated)
        presentCard()
    }

    func finishRecall() {
        guard recall != nil else { return }
        recall=nil
        restorePriorLesson()
    }
}
